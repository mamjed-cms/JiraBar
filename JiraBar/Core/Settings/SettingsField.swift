import Foundation

/// A field in Settings that a remedy focuses (§6). `issues` focuses "Start from"; `advancedQuery`
/// expands Advanced and focuses its field.
enum SettingsField: Hashable, Sendable {
    case site
    case jiraURL
    case email
    case username
    case credential
    case issues
    case advancedQuery
    case limit

    /// The field a `Route.settings(focus:)` remedy from the issue window asks for.
    init(_ focus: SettingsFocus, instance: JiraInstanceType, queryIsAsWritten: Bool) {
        switch focus {
        case .site: self = instance == .cloud ? .site : .jiraURL
        case .credential: self = .credential
        case .username: self = .username
        case .query: self = queryIsAsWritten ? .advancedQuery : .issues
        }
    }

    /// The fields whose focus makes "Check connection" the default action (§2.2 E5).
    var isSignInField: Bool {
        switch self {
        case .email, .username, .credential: true
        default: false
        }
    }
}
