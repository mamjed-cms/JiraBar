import Foundation

/// The Settings field a remedy focuses (§2.6 ⌘,, settings §3).
enum SettingsFocus: Hashable, Sendable {
    case site
    case credential
    case query
    /// Server personal access token: the optional username field.
    case username
}

/// Everywhere the window can send the developer (§6.2).
enum Route: Hashable, Sendable {
    case issue(key: String)
    case searchResults
    case createIssue
    case help
    case settings(focus: SettingsFocus?)
    case about
    case releasePage(URL)

    /// JiraBar Help (OD10).
    static let helpAddress = "https://github.com/mamjed-cms/JiraBar#readme"

    /// Routes that hand off to the default browser.
    var isBrowserRoute: Bool {
        switch self {
        case .issue, .searchResults, .createIssue, .help, .releasePage: true
        case .settings, .about: false
        }
    }

    /// The web address, or `nil` for window routes and for an unusable configuration.
    /// Help and the release page need no configuration. Search results use the effective query, so an
    /// empty stored query opens "my open issues" (OD-Q7).
    func url(endpoints: JiraEndpoints?, jql: String) -> URL? {
        switch self {
        case .issue(let key): endpoints?.browseURL(issueKey: key)
        case .searchResults: endpoints?.searchResultsURL(jql: DefaultQuery.effective(jql))
        case .createIssue: endpoints?.createIssueURL
        case .help: URL(string: Self.helpAddress)
        case .releasePage(let url): url
        case .settings, .about: nil
        }
    }
}
