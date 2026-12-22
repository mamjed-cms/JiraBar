import Foundation

/// Builds Jira request headers. Pure and Foundation-only so it can be unit tested.
enum JiraAuth {
    /// - Cloud: always Basic (email + API token).
    /// - Server `.basic`: Basic (username + password), for Jira Server before 8.14.
    /// - Server `.pat`: Bearer token, for Jira Server 8.14+ / Data Center.
    /// No `Authorization` header is sent when the token is empty.
    static func headers(
        instanceType: JiraInstanceType,
        serverAuthType: JiraServerAuthType,
        username: String,
        token: String
    ) -> [String: String] {
        var headers = ["Accept": "application/json"]
        guard !token.isEmpty else { return headers }

        switch instanceType {
        case .cloud:
            headers["Authorization"] = basic(username: username, password: token)
        case .server:
            switch serverAuthType {
            case .basic: headers["Authorization"] = basic(username: username, password: token)
            case .pat:   headers["Authorization"] = "Bearer \(token)"
            }
        }
        return headers
    }

    private static func basic(username: String, password: String) -> String {
        let credential = Data("\(username):\(password)".utf8).base64EncodedString()
        return "Basic \(credential)"
    }
}
