import Foundation
import Alamofire
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "JiraClient.Settings")

/// The requests Settings makes (settings DESIGN §2.4, §2.6, A13, A36). Every URL comes from
/// `JiraEndpoints` for the saved site and carries the existing auth headers (P14). Cloud and Server
/// paths stay explicit (`AGENTS.md`); completions arrive on the main actor.
extension JiraClient {
    typealias SettingsCompletion<T> = @MainActor @Sendable (Result<T, CheckFailure>) -> Void

    // MARK: - Lists

    /// Cloud: the first 100 projects by name, a `query` search, or the chosen `keys`; a 404 is an
    /// empty page (no match with a query, no projects without one, F14). Server: the whole list once.
    func getProjects(query: String? = nil, keys: [String] = [], completion: @escaping SettingsCompletion<JiraProjectPage>) {
        let url = endpoints.projectsURL(query: query, keys: keys)
        switch instanceType {
        case .cloud:
            fetch(url, as: JiraProjectPage.self) { result in
                if case .failure(.serverError(404)) = result {
                    completion(.success(JiraProjectPage(values: [], isLast: true, total: 0)))
                } else {
                    completion(result)
                }
            }
        case .server:
            fetch(url, as: [JiraProjectDto].self) { result in
                completion(result.map { JiraProjectPage(values: $0, isLast: true, total: $0.count) })
            }
        }
    }

    func getIssueTypes(completion: @escaping SettingsCompletion<[JiraNamedDto]>) {
        fetch(endpoints.issueTypesURL, as: [JiraNamedDto].self, completion: completion)
    }

    /// Cloud pages `/priority/search` until `isLast` (at most 20 pages); Server lists `/priority`.
    func getPriorities(completion: @escaping SettingsCompletion<[JiraNamedDto]>) {
        switch instanceType {
        case .cloud:
            getPriorityPages(startAt: 0, collected: [], pagesLeft: 20, completion: completion)
        case .server:
            fetch(endpoints.prioritiesURL(), as: [JiraNamedDto].self, completion: completion)
        }
    }

    private func getPriorityPages(
        startAt: Int, collected: [JiraNamedDto], pagesLeft: Int, completion: @escaping SettingsCompletion<[JiraNamedDto]>
    ) {
        fetch(endpoints.prioritiesURL(startAt: startAt), as: JiraPriorityPage.self) { [weak self] result in
            switch result {
            case .failure(let failure):
                completion(.failure(failure))
            case .success(let page):
                let all = collected + page.values
                if page.isLast == false, !page.values.isEmpty, pagesLeft > 1, let self {
                    self.getPriorityPages(startAt: startAt + page.values.count, collected: all, pagesLeft: pagesLeft - 1, completion: completion)
                } else {
                    completion(.success(all))
                }
            }
        }
    }

    func getFavouriteFilters(completion: @escaping SettingsCompletion<[JiraFilterDto]>) {
        fetch(endpoints.favouriteFiltersURL, as: [JiraFilterDto].self, completion: completion)
    }

    /// A saved filter in use but not starred, for its name (§3.2). Cloud answers 400 when the filter
    /// is gone or not shared (P25).
    func getFilter(id: Int, completion: @escaping SettingsCompletion<JiraFilterDto>) {
        fetch(endpoints.filterURL(id: id), as: JiraFilterDto.self, completion: completion)
    }

    /// `/statuscategory` (P24). Not requested by Settings (§2.4); the A39 fallback.
    func getStatusCategories(completion: @escaping SettingsCompletion<[JiraStatusCategoryDto]>) {
        fetch(endpoints.statusCategoriesURL, as: [JiraStatusCategoryDto].self, completion: completion)
    }

    // MARK: - Checks

    /// The save check (A36), also the second half of "Check connection" (A13): one search with the
    /// query and `maxResults=1`. Reports acceptance or a failure; never a count.
    func checkQuery(jql: String, completion: @escaping SettingsCompletion<Void>) {
        let parameters: [String: any Sendable] = ["jql": jql, "maxResults": 1, "fields": "id"]
        fetch(endpoints.searchURL, parameters: parameters, as: JiraSearchCheckDto.self) { result in
            completion(result.map { _ in () })
        }
    }

    /// "Check connection" (A13, replaces `JiraTokenValidator`): the existing credential probe (P11),
    /// then one search with the query. Reports who Jira says is signed in (§3.1 2d).
    func checkConnection(jql: String, completion: @escaping SettingsCompletion<IdentityConfirmation>) {
        switch instanceType {
        case .cloud:
            fetch(endpoints.myselfURL, as: JiraMyselfDto.self) { [weak self] result in
                switch result {
                case .failure(let failure):
                    completion(.failure(failure))
                case .success(let myself):
                    let hasID = !(myself.accountId ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    let identity: IdentityConfirmation = hasID ? .confirmed : .notConfirmed(serverTokenWithoutUsername: false)
                    self?.checkQuery(jql: jql) { completion($0.map { identity }) }
                }
            }
        case .server:
            // /myself returns 401 on some Server instances even with valid PATs: probe with a search
            // that needs a user context, and read X-AUSERNAME (P11, P19).
            let parameters: [String: any Sendable] = ["jql": "reporter = currentUser()", "maxResults": 1, "fields": "id"]
            fetchWithResponse(endpoints.serverSearchURL, parameters: parameters, as: JiraSearchCheckDto.self) { [weak self] result, http in
                guard let self else { return }
                switch result {
                case .failure(let failure):
                    completion(.failure(failure))
                case .success:
                    let header = http?.value(forHTTPHeaderField: "X-AUSERNAME")
                    if case .identity = SignedInIdentity.reading(serverUsernameHeader: header) {
                        self.checkQuery(jql: jql) { completion($0.map { .confirmed }) }
                    } else if !self.jiraServerUsername.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        self.checkQuery(jql: jql) { completion($0.map { .confirmed }) }
                    } else {
                        self.confirmServerIdentity(jql: jql, completion: completion)
                    }
                }
            }
        }
    }

    /// No `X-AUSERNAME` and no username: ask `/rest/api/2/myself`, then run the query.
    private func confirmServerIdentity(jql: String, completion: @escaping SettingsCompletion<IdentityConfirmation>) {
        let isToken = serverAuthType == .pat
        fetch(endpoints.serverMyselfURL, as: JiraMyselfDto.self) { [weak self] result in
            let identity: IdentityConfirmation
            if case .success(let myself) = result, !(myself.name ?? "").isEmpty {
                identity = .confirmed
            } else {
                identity = .notConfirmed(serverTokenWithoutUsername: isToken)
            }
            self?.checkQuery(jql: jql) { completion($0.map { identity }) }
        }
    }

    // MARK: - Internals

    private func fetch<T: Decodable & Sendable>(
        _ url: URL?,
        parameters: [String: any Sendable]? = nil,
        as type: T.Type,
        completion: @escaping SettingsCompletion<T>
    ) {
        fetchWithResponse(url, parameters: parameters, as: type) { result, _ in completion(result) }
    }

    private func fetchWithResponse<T: Decodable & Sendable>(
        _ url: URL?,
        parameters: [String: any Sendable]? = nil,
        as type: T.Type,
        completion: @escaping @MainActor @Sendable (Result<T, CheckFailure>, HTTPURLResponse?) -> Void
    ) {
        guard let url else {
            logger.error("Invalid Jira configuration, skipping Settings request")
            completion(.failure(.invalidSite), nil)
            return
        }
        let instance = instanceType
        AF.request(url, method: .get, parameters: parameters, headers: authHeaders())
            .validate(statusCode: 200..<300)
            .responseDecodable(of: T.self, queue: .main) { response in
                MainActor.assumeIsolated {
                    switch response.result {
                    case .success(let value):
                        let header = response.response?.value(forHTTPHeaderField: "X-AUSERNAME")
                        if instance == .server, case .anonymous = SignedInIdentity.reading(serverUsernameHeader: header) {
                            completion(.failure(.signInRejected(.anonymous)), response.response)
                        } else {
                            completion(.success(value), response.response)
                        }
                    case .failure(let error):
                        logger.error("Settings request failed: \(error.localizedDescription, privacy: .private)")
                        let failure = JiraRequestFailure(response: response, error: error).classify(instance: instance)
                        completion(.failure(failure), response.response)
                    }
                }
            }
    }
}
