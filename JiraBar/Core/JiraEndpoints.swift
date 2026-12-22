import Foundation

/// Builds every Jira URL the app uses. Pure and Foundation-only so it can be unit tested.
///
/// All builders return `nil` for invalid configuration (bad org name, unusable host, empty issue key)
/// instead of producing a malformed or redirected URL. Credentials are attached to these URLs, so
/// the Cloud org name is restricted to `[A-Za-z0-9-]+` to stop values like `evil.com/#` from
/// redirecting requests to another host.
struct JiraEndpoints {
    let instanceType: JiraInstanceType
    let orgName: String
    let jiraHost: String

    // MARK: - Base

    /// Jira Server/Data Center only supports REST API v2.
    /// Cloud supports both v2 and v3; v3 is used on Cloud for richer field types.
    var apiVersion: String {
        switch instanceType {
        case .cloud:  return "3"
        case .server: return "2"
        }
    }

    /// Cloud introduced `/search/jql`; Server only supports `/search`.
    var searchPath: String {
        instanceType == .cloud ? "search/jql" : "search"
    }

    /// Scheme + host (+ context path for Server), without trailing slash. `nil` when the configuration is unusable.
    var baseURL: URL? {
        baseComponents()?.url
    }

    // MARK: - REST endpoints

    var searchURL: URL? {
        restURL(version: apiVersion, tail: searchPath)
    }

    /// Cloud-only auth probe (`/rest/api/3/myself`).
    var myselfURL: URL? {
        restURL(version: apiVersion, tail: "myself")
    }

    /// Server-only credential probe uses the plain v2 search endpoint.
    var serverSearchURL: URL? {
        restURL(version: "2", tail: "search")
    }

    /// Transitions always use REST v2 on both Cloud and Server.
    func transitionsURL(issueKey: String) -> URL? {
        guard let segment = Self.encodeComponent(issueKey) else { return nil }
        return restURL(version: "2", tail: "issue/\(segment)/transitions")
    }

    // MARK: - Browser URLs

    func browseURL(issueKey: String) -> URL? {
        guard let segment = Self.encodeComponent(issueKey) else { return nil }
        return webURL(path: "/browse/\(segment)")
    }

    func searchResultsURL(jql: String) -> URL? {
        guard let encoded = Self.encodeComponent(jql, allowEmpty: true) else { return nil }
        return webURL(path: "/issues", percentEncodedQuery: "jql=\(encoded)")
    }

    var createIssueURL: URL? {
        webURL(path: "/secure/CreateIssue!default.jspa")
    }

    // MARK: - Internals

    private func baseComponents() -> URLComponents? {
        switch instanceType {
        case .cloud:
            guard Self.isValidOrgName(orgName) else { return nil }
            var components = URLComponents()
            components.scheme = "https"
            components.host = "\(orgName).atlassian.net"
            return components
        case .server:
            // Trim whitespace and any slashes the user may have typed around the host.
            let trimmed = jiraHost
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard !trimmed.isEmpty,
                  var components = URLComponents(string: trimmed),
                  let scheme = components.scheme?.lowercased(),
                  scheme == "http" || scheme == "https",
                  let host = components.host, !host.isEmpty,
                  components.query == nil, components.fragment == nil
            else { return nil }
            components.scheme = scheme
            // Keep a context path such as https://host/jira, minus trailing slashes.
            var path = components.percentEncodedPath
            while path.hasSuffix("/") { path.removeLast() }
            components.percentEncodedPath = path
            return components
        }
    }

    private func restURL(version: String, tail: String) -> URL? {
        webURL(path: "/rest/api/\(version)/\(tail)")
    }

    /// `path` must already be percent-encoded and start with `/`.
    private func webURL(path: String, percentEncodedQuery: String? = nil) -> URL? {
        guard var components = baseComponents() else { return nil }
        components.percentEncodedPath += path
        components.percentEncodedQuery = percentEncodedQuery
        return components.url
    }

    static func isValidOrgName(_ name: String) -> Bool {
        guard !name.isEmpty else { return false }
        return name.unicodeScalars.allSatisfy { scalar in
            switch scalar.value {
            case 0x30...0x39, 0x41...0x5A, 0x61...0x7A, 0x2D: return true // 0-9 A-Z a-z -
            default: return false
            }
        }
    }

    private static let unreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )

    /// Percent-encodes everything except RFC 3986 unreserved characters, so it is safe both as a
    /// single path segment and as a query value (`&`, `=`, `+`, `#`, `/` and spaces are escaped).
    static func encodeComponent(_ value: String, allowEmpty: Bool = false) -> String? {
        if value.isEmpty { return allowEmpty ? "" : nil }
        return value.addingPercentEncoding(withAllowedCharacters: unreserved)
    }
}
