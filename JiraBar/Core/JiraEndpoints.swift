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

    // MARK: - Lists for Settings (settings DESIGN §2.4)

    /// Server/Data Center `GET /rest/api/2/myself` (identity check when no `X-AUSERNAME` arrives).
    var serverMyselfURL: URL? {
        restURL(version: "2", tail: "myself")
    }

    /// Cloud: `GET /rest/api/3/project/search?orderBy=name&maxResults=100`, with `query` for a search
    /// and `keys` (up to 50) for chosen projects not on the first page (P21, A35).
    /// Server: `GET /rest/api/2/project`, once, filtered locally; `query` and `keys` are ignored.
    func projectsURL(query: String? = nil, keys: [String] = []) -> URL? {
        switch instanceType {
        case .cloud:
            var items = [URLQueryItem(name: "orderBy", value: "name"), URLQueryItem(name: "maxResults", value: "100")]
            if let query, !query.isEmpty { items.append(URLQueryItem(name: "query", value: query)) }
            for key in keys.prefix(50) { items.append(URLQueryItem(name: "keys", value: key)) }
            return restURL(version: "3", tail: "project/search", queryItems: items)
        case .server:
            return restURL(version: "2", tail: "project")
        }
    }

    /// `GET /rest/api/{3|2}/issuetype` (P22).
    var issueTypesURL: URL? {
        restURL(version: apiVersion, tail: "issuetype")
    }

    /// Cloud: `GET /rest/api/3/priority/search?maxResults=50&startAt=…`, paged until `isLast` (P23).
    /// Server: `GET /rest/api/2/priority`.
    func prioritiesURL(startAt: Int = 0) -> URL? {
        switch instanceType {
        case .cloud:
            restURL(version: "3", tail: "priority/search", queryItems: [
                URLQueryItem(name: "maxResults", value: "50"),
                URLQueryItem(name: "startAt", value: String(startAt))
            ])
        case .server:
            restURL(version: "2", tail: "priority")
        }
    }

    /// `GET /rest/api/{3|2}/filter/favourite` (P25).
    var favouriteFiltersURL: URL? {
        restURL(version: apiVersion, tail: "filter/favourite")
    }

    /// `GET /rest/api/{3|2}/filter/{id}` for a saved filter in use but not starred (P25).
    func filterURL(id: Int) -> URL? {
        guard id > 0 else { return nil }
        return restURL(version: apiVersion, tail: "filter/\(id)")
    }

    /// `GET /rest/api/{3|2}/statuscategory` (P24). Settings does not request it (§2.4); it is the
    /// A39 fallback.
    var statusCategoriesURL: URL? {
        restURL(version: apiVersion, tail: "statuscategory")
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

    private func restURL(version: String, tail: String, queryItems: [URLQueryItem] = []) -> URL? {
        guard !queryItems.isEmpty else { return webURL(path: "/rest/api/\(version)/\(tail)") }
        let query = queryItems.compactMap { item -> String? in
            guard let name = Self.encodeComponent(item.name),
                  let value = Self.encodeComponent(item.value ?? "", allowEmpty: true) else { return nil }
            return "\(name)=\(value)"
        }.joined(separator: "&")
        return webURL(path: "/rest/api/\(version)/\(tail)", percentEncodedQuery: query)
    }

    /// The host only, for copy (`acme.atlassian.net`); `nil` when the configuration is unusable (F10).
    var host: String? {
        baseComponents()?.host?.lowercased()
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
