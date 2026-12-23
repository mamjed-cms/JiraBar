import Foundation
import Alamofire
import Defaults
import UserNotifications
import KeychainAccess
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "JiraClient")


enum JiraClientError: LocalizedError {
    case invalidConfiguration

    var errorDescription: String? { "Invalid Jira configuration" }
}

/// One search: the decoded response and the `X-AUSERNAME` header Server sends with it (P19).
struct JiraSearchResult: Sendable {
    let response: JiraResponse
    let usernameHeader: String?
}

@MainActor
public class JiraClient {
    @Default(.instanceType) var instanceType
    @Default(.serverAuthType) var serverAuthType
    @Default(.orgName) var orgName
    @Default(.jiraHost) var jiraHost
    @Default(.jiraUsername) var jiraUsername
    @Default(.jiraServerUsername) var jiraServerUsername
    @Default(.jql) var jql
    @Default(.maxResults) var maxResults
    
    @FromKeychain(.jiraToken) var jiraToken
    @FromKeychain(.jiraServerToken) var jiraServerToken

    // MARK: - URL and auth helpers

    /// URL construction lives in the pure `JiraEndpoints` type (see Core/).
    var endpoints: JiraEndpoints {
        JiraEndpoints(instanceType: instanceType, orgName: orgName, jiraHost: jiraHost)
    }

    private var activeUsername: String {
        switch instanceType {
        case .cloud:  return jiraUsername
        case .server: return jiraServerUsername
        }
    }

    private var activeToken: String {
        switch instanceType {
        case .cloud:  return jiraToken
        case .server: return jiraServerToken
        }
    }

    /// Whether the configuration has a site and a credential (§3 Unconfigured; the Server placeholder
    /// host counts as missing). An empty query is not missing (OD-Q7).
    var configurationStatus: ConfigurationStatus {
        let hasCredential: Bool = switch (instanceType, serverAuthType) {
        case (.server, .pat): !activeToken.isEmpty
        default: !activeToken.isEmpty && !activeUsername.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return ConfigurationStatus.evaluate(
            instance: instanceType, orgName: orgName, jiraHost: jiraHost, hasCredential: hasCredential
        )
    }

    /// `{credential}` in copy.
    var authKind: JiraAuthKind { JiraAuthKind(instance: instanceType, serverAuth: serverAuthType) }

    /// `{site}`: `acme.atlassian.net` or the Server host.
    var siteName: String {
        endpoints.host ?? (instanceType == .cloud ? "\(orgName).atlassian.net" : jiraHost)
    }

    /// The configured email or username; hashed into the snapshot's account signature, never stored plain.
    var accountLogin: String { activeUsername }

    /// The Server username typed in Settings, used when a search carries no `X-AUSERNAME` (A23).
    var configuredServerUsername: String? {
        guard instanceType == .server else { return nil }
        let name = jiraServerUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    func authHeaders() -> HTTPHeaders {
        HTTPHeaders(JiraAuth.headers(
            instanceType: instanceType,
            serverAuthType: serverAuthType,
            username: activeUsername,
            token: activeToken
        ))
    }

    // MARK: - API calls

    /// The one search per refresh (P1, §6.1): the ranking fields and the transitions, with the
    /// `X-AUSERNAME` header handed back for the Server identity (P19).
    func getIssuesByJql(completion: @escaping @MainActor @Sendable (Result<JiraSearchResult, any Error>) -> Void) -> Void {
        guard let url = endpoints.searchURL else {
            // Not notified here: the caller gates background-refresh error notifications.
            logger.error("Invalid Jira configuration, skipping search request")
            completion(.failure(JiraClientError.invalidConfiguration))
            return
        }
        let parameters: [String: any Sendable] = [
            "jql": DefaultQuery.effective(jql),
            "fields": "id,assignee,summary,status,issuetype,project,priority,duedate,updated",
            "expand": "transitions",
            "maxResults": maxResults
        ]

        AF.request(url, method: .get, parameters: parameters, headers: authHeaders())
            .validate(statusCode: 200..<300)
            .responseDecodable(of: JiraResponse.self, queue: .main) { response in
                MainActor.assumeIsolated {
                    switch response.result {
                    case .success(let decoded):
                        let header = response.response?.value(forHTTPHeaderField: "X-AUSERNAME")
                        completion(.success(JiraSearchResult(response: decoded, usernameHeader: header)))
                    case .failure(let error):
                        logger.error("Request failed: \(error.localizedDescription, privacy: .private)")
                        // Same description as before (notifications are unchanged); Settings reads the details.
                        completion(.failure(JiraRequestFailure(response: response, error: error)))
                    }
                }
            }
    }

    /// The signed-in user (§2.5): Cloud `GET /rest/api/3/myself` for `accountId` (P18), Server
    /// `GET /rest/api/2/myself` for `name` (P20). A failure carries its HTTP status (`JiraRequestFailure`).
    func getMyself(completion: @escaping @MainActor @Sendable (Result<JiraMyself, any Error>) -> Void) {
        let url = instanceType == .cloud ? endpoints.myselfURL : endpoints.serverMyselfURL
        guard let url else {
            completion(.failure(JiraClientError.invalidConfiguration))
            return
        }
        AF.request(url, method: .get, headers: authHeaders())
            .validate(statusCode: 200..<300)
            .responseDecodable(of: JiraMyself.self, queue: .main) { response in
                MainActor.assumeIsolated {
                    switch response.result {
                    case .success(let myself):
                        completion(.success(myself))
                    case .failure(let error):
                        logger.error("Identity probe failed: \(error.localizedDescription, privacy: .private)")
                        completion(.failure(JiraRequestFailure(response: response, error: error)))
                    }
                }
            }
    }

    /// Moves an issue (P7). The caller classifies a failure (`MoveOutcome.classify`) from the
    /// `JiraRequestFailure` and decides what to show or notify (§2.7.4, §2.7.5).
    func transitionIssue(issueKey: String, to: String, completion: @escaping @MainActor @Sendable (Result<Void, any Error>) -> Void) -> Void {
        guard let url = endpoints.transitionsURL(issueKey: issueKey) else {
            logger.error("Invalid Jira configuration, skipping transition request")
            completion(.failure(JiraClientError.invalidConfiguration))
            return
        }
        let parameters = [
            "transition": [
                "id": to
            ]
        ]
        
        var headers = authHeaders()
        headers.add(.contentType("application/json"))

        AF.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .validate(statusCode: 200..<300)
            .response(queue: .main) { response in
                MainActor.assumeIsolated {
                    switch response.result {
                    case .success:
                        completion(.success(()))
                    case .failure(let error):
                        logger.error("Request failed: \(error.localizedDescription, privacy: .private)")
                        completion(.failure(JiraRequestFailure(response: response, error: error)))
                    }
                }
            }
    }
    
    func validateCredentials(completion: @escaping @MainActor @Sendable (Bool) -> Void) {
        switch instanceType {
        case .cloud:
            // Cloud: /myself is a reliable auth probe
            guard let url = endpoints.myselfURL else {
                logger.error("Invalid Jira configuration, cannot validate credentials")
                completion(false)
                return
            }
            AF.request(url, method: .get, parameters: nil, headers: authHeaders())
                .validate(statusCode: 200..<300)
                .response(queue: .main) { response in
                    MainActor.assumeIsolated {
                        switch response.result {
                        case .success:  completion(true)
                        case .failure(let error):
                            logger.error("Credential check failed: \(error.localizedDescription, privacy: .private)")
                            completion(false)
                        }
                    }
                }
        case .server:
            // /myself returns 401 on some Server instances even with valid PATs.
            // Validate via a lightweight search and require a non-anonymous user context.
            guard let url = endpoints.serverSearchURL else {
                logger.error("Invalid Jira configuration, cannot validate credentials")
                completion(false)
                return
            }
            let parameters: [String: any Sendable] = ["jql": "reporter = currentUser()", "maxResults": 1]
            AF.request(url, method: .get, parameters: parameters, headers: authHeaders())
                .validate(statusCode: 200..<300)
                .responseData(queue: .main) { response in
                    MainActor.assumeIsolated {
                        switch response.result {
                        case .success:
                            let usernameHeader = response.response?
                                .value(forHTTPHeaderField: "X-AUSERNAME")?
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                                .lowercased()
                            if let usernameHeader, !usernameHeader.isEmpty {
                                completion(usernameHeader != "anonymous")
                            } else {
                                completion(true)
                            }
                        case .failure(let error):
                            logger.error("Credential check failed: \(error.localizedDescription, privacy: .private)")
                            completion(false)
                        }
                    }
                }
        }
    }
}


func sendNotification(title: String = "JiraBar Error", body: String = "") {
  let content = UNMutableNotificationContent()
  content.title = title

  if body.count > 0 {
    content.body = body
  }

  let uuidString = UUID().uuidString
  let request = UNNotificationRequest(
    identifier: uuidString,
    content: content, trigger: nil)

  _ = NotificationAuthorization.requested
  UNUserNotificationCenter.current().add(request)
}

/// Authorization is requested lazily, once, on the first notification (same moment as before).
private enum NotificationAuthorization {
    static let requested: Void = {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }()
}
