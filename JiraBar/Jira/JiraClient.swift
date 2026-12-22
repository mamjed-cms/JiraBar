import Foundation
import Alamofire
import Defaults
import UserNotifications
import KeychainAccess
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "JiraClient")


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

    private func authHeaders() -> HTTPHeaders {
        HTTPHeaders(JiraAuth.headers(
            instanceType: instanceType,
            serverAuthType: serverAuthType,
            username: activeUsername,
            token: activeToken
        ))
    }

    private func reportInvalidConfiguration(_ what: String) {
        logger.error("Invalid Jira configuration, skipping request: \(what, privacy: .public)")
        sendNotification(body: "Invalid Jira configuration")
    }

    // MARK: - API calls

    func getIssuesByJql(completion: @escaping @MainActor @Sendable (JiraResponse) -> Void) -> Void {
        guard let url = endpoints.searchURL else {
            reportInvalidConfiguration("search URL")
            completion(JiraResponse())
            return
        }
        let parameters: [String: any Sendable] = [
            "jql": jql,
            "fields": "id,assignee,summary,status,issuetype,project",
            "maxResults": maxResults
        ]

        AF.request(url, method: .get, parameters: parameters, headers: authHeaders())
            .validate(statusCode: 200..<300)
            .responseDecodable(of: JiraResponse.self, queue: .main) { response in
                MainActor.assumeIsolated {
                    switch response.result {
                    case .success(let response):
                        completion(response)
                    case .failure(let error):
                        logger.error("Request failed: \(error.localizedDescription, privacy: .private)")
                        completion(JiraResponse())
                        sendNotification(body: error.localizedDescription)
                    }
                }
            }
    }
    
    func getTransitionsByIssueKey(issueKey: String, completion: @escaping @MainActor @Sendable ([Transition]) -> Void) -> Void {
        guard let url = endpoints.transitionsURL(issueKey: issueKey) else {
            reportInvalidConfiguration("transitions URL")
            completion([Transition]())
            return
        }

        AF.request(url, method: .get, parameters: nil, headers: authHeaders())
            .validate(statusCode: 200..<300)
            .responseDecodable(of: TransitionsResponse.self, queue: .main) { response in
                MainActor.assumeIsolated {
                    switch response.result {
                    case .success(let response):
                        completion(response.transitions)
                    case .failure(let error):
                        logger.error("Request failed: \(error.localizedDescription, privacy: .private)")
                        completion([Transition]())
                        sendNotification(body: error.localizedDescription)
                    }
                }
            }
    }
    
    func transitionIssue(issueKey: String, to: String, completion: @escaping @MainActor @Sendable () -> Void) -> Void {
        guard let url = endpoints.transitionsURL(issueKey: issueKey) else {
            reportInvalidConfiguration("transition URL")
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
                        sendNotification(title: "JiraBar", body: "Successfully transitioned issue")
                        completion()
                    case .failure(let error):
                        logger.error("Request failed: \(error.localizedDescription, privacy: .private)")
                        sendNotification(body: error.localizedDescription)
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
