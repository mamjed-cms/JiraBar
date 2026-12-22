import Foundation

// The value types `PopoverSummary` resolves for the views. Foundation-only: symbols are SF Symbol
// names, emphasis is an enum, and every string is final copy from `PopoverCopy`.

/// A list row's identity: a listed issue, or the "Open {KEY} in Jira" row.
enum RowID: Hashable, Sendable {
    case issue(String)
    case openKey(String)

    var key: String {
        switch self {
        case .issue(let key), .openKey(let key): key
        }
    }
}

/// What a button or the Return key does.
enum PopoverCommand: Hashable, Sendable {
    case route(Route)
    /// "Try again": re-runs the identity probe and the search (⌘R).
    case tryAgain
    case refresh
}

struct CommandButton: Hashable, Sendable {
    let title: String
    let command: PopoverCommand
    /// The one prominent button of a statement is its default (Return).
    let isProminent: Bool
}

// MARK: - Sync rail

enum RailEmphasis: Hashable, Sendable {
    /// `.footnote` `.secondary`, no symbol.
    case quiet
    /// Leading symbol, `.primary` semibold.
    case attention
}

enum RailButton: Hashable, Sendable {
    /// Borderless `arrow.clockwise`, labelled "Refresh now".
    case refreshIcon
    /// The icon grows a "Refresh" label (attention states).
    case refreshLabelled
    case openSettings(SettingsFocus?)
    /// Progress in C1's frame while a refresh runs.
    case progress
    case none
}

struct RailContent: Hashable, Sendable {
    var text: String
    /// Query rejected: Jira's first error message, up to two lines.
    var detailText: String?
    var symbol: String?
    var emphasis: RailEmphasis
    var button: RailButton
}

// MARK: - Detail

struct IssueMetadata: Hashable, Sendable {
    let key: String
    let assignee: String
    let typeName: String
    let projectName: String
}

/// A move failure shown under the status line, with its remedy button when it has one.
struct InlineMessage: Hashable, Sendable {
    let text: String
    let detailText: String?
    let button: CommandButton?
}

struct IssueDetail: Hashable, Sendable {
    var key: String
    var summary: String
    /// Only for an issue that needs you (reasons, strongest first, then the marker word); for any other
    /// issue only the marker word, if any.
    var reasonLine: String?
    var reasonSymbol: String?
    /// The overdue symbol is the only red in the window, always beside its text.
    var reasonSymbolIsAlert: Bool
    var stage: WorkflowStage
    /// The status name, or "Moving to {status}…", or "Moved. Refresh to see its new status."
    var statusText: String
    var isMovePending: Bool
    var transitions: [TransitionOption]
    var moveEnabled: Bool
    /// "Moved to {status}" for 4 s after a successful move.
    var moveFootnote: String?
    var inlineMessage: InlineMessage?
    var factsLine: String
    var metadata: IssueMetadata
    var showsMoveButton: Bool { !transitions.isEmpty }
}

enum StatementKind: Hashable, Sendable {
    case allClear
    case allClearCapped
    case allClearUnranked
    case allClearStale
    case emptyQuery
    case unconfigured
    case unavailable
    case identityChecking
    case accountNotConfirmed
    case findNoMatch
    case findStillLoading
    case unlistedKey
}

struct DetailStatement: Hashable, Sendable {
    var kind: StatementKind
    /// The bold first line; the heading for VoiceOver.
    var title: String
    var lines: [String]
    /// The prominent button first; it is the default (Return).
    var buttons: [CommandButton]

    var defaultButton: CommandButton? { buttons.first(where: \.isProminent) }
}

enum DetailContent: Hashable, Sendable {
    case issue(IssueDetail)
    case statement(DetailStatement)
    /// Loading without cache: static redacted lines, no shimmer.
    case placeholder
}

// MARK: - List

struct ListRow: Hashable, Sendable, Identifiable {
    var id: RowID
    /// The summary, or "Open {KEY} in Jira".
    var title: String
    var key: String
    /// `nil` for the "Open {KEY} in Jira" row.
    var stage: WorkflowStage?
    /// Short form (§4.4), strongest reason only.
    var reasonLabel: String?
    /// Only in "Needs you"; elsewhere the reason is plain secondary text (F8).
    var reasonSymbol: String?
    var reasonSymbolIsAlert: Bool
    var marker: ChangeMarker?
    var isMovePending: Bool
    var transitions: [TransitionOption]
    var accessibilityLabel: String
    /// Every reason, detail form.
    var accessibilityValue: String?
}

struct ListSection: Hashable, Sendable, Identifiable {
    var id: String
    /// `nil` for the headerless "Open {KEY} in Jira" section.
    var title: String?
    var count: String?
    /// `nil` for "Needs you" (no stage symbol).
    var stage: WorkflowStage?
    var isNeedsYou: Bool
    var rows: [ListRow]

    /// "Needs you · 2", "In Progress · 1", "Needs you · 2 of the first 10".
    var headerText: String? {
        guard let title else { return nil }
        guard let count else { return title }
        return "\(title) · \(count)"
    }
}

struct CappedNotice: Hashable, Sendable {
    let text: String
    let linkTitle: String
    let route: Route
}
