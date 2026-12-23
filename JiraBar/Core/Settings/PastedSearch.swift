import Foundation

/// What a pasted string holds (§2.5, A33). The text is read locally; a link is never fetched.
enum PastedSearch: Hashable, Sendable {
    /// JQL from a link on the configured site, or text that reads whole as JQL.
    case jql(String, fromLink: Bool)
    /// A saved filter link on the configured site.
    case savedFilter(Int)
    /// A link on another host, or under another path than the configured Server URL (P14).
    case otherSite(host: String, isSavedFilter: Bool)
    /// A link on the configured site with neither a `jql` nor a positive `filter` parameter.
    case noSearch
    /// Empty or white space.
    case noText
    /// Anything else, including prose (§2.5).
    case notJiraText

    static func read(_ text: String, site: JiraEndpoints) -> PastedSearch {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .noText }
        let lower = trimmed.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") {
            return readLink(trimmed, site: site)
        }
        return JQLClauses.looksLikeJQL(trimmed) ? .jql(trimmed, fromLink: false) : .notJiraText
    }

    private static func readLink(_ text: String, site: JiraEndpoints) -> PastedSearch {
        guard let components = URLComponents(string: text), let host = components.host?.lowercased(), !host.isEmpty else {
            return .notJiraText
        }
        let items = queryItems(components)
        let jql = items["jql"] ?? items["jqlquery"]
        let filterID = items["filter"].flatMap(Int.init).flatMap { $0 > 0 ? $0 : nil }
        let isSavedFilter = jql == nil && filterID != nil

        guard let base = site.baseURL.flatMap({ URLComponents(url: $0, resolvingAgainstBaseURL: false) }),
              let siteHost = base.host?.lowercased()
        else {
            return .otherSite(host: host, isSavedFilter: isSavedFilter)
        }
        if host != siteHost || components.port != base.port {
            return .otherSite(host: host, isSavedFilter: isSavedFilter)
        }
        let basePath = base.percentEncodedPath.lowercased()
        let linkPath = components.percentEncodedPath.lowercased()
        if !basePath.isEmpty, linkPath != basePath, !linkPath.hasPrefix(basePath + "/") {
            let segment = linkPath.split(separator: "/").first.map { "/\($0)" } ?? ""
            return .otherSite(host: host + segment, isSavedFilter: isSavedFilter)
        }
        if let jql, !jql.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .jql(jql, fromLink: true)
        }
        if let filterID { return .savedFilter(filterID) }
        return .noSearch
    }

    /// Query items by lower-cased name (first wins), decoded as a form: `+` is a space.
    private static func queryItems(_ components: URLComponents) -> [String: String] {
        var result: [String: String] = [:]
        for item in components.percentEncodedQueryItems ?? [] {
            let name = item.name.lowercased()
            guard result[name] == nil, let raw = item.value else { continue }
            let value = raw.replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? raw
            result[name] = value
        }
        return result
    }
}
