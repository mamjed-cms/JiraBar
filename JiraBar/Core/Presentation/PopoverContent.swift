import Foundation

// The value types `PopoverSummary` resolves for the views. Foundation-only: symbols are SF Symbol
// names, emphasis is an enum, and every string is final copy from `PopoverCopy`.

/// A selectable stop in the list (§2.6 ↑↓): a listed issue, the "Open {KEY} in Jira" row, or a
/// done-stage section title.
enum RowID: Hashable, Sendable {
    case issue(String)
    case openKey(String)
    /// A done-stage section title, by section id.
    case section(String)

    /// The issue key of an issue row or the key row; `nil` for a section title.
    var issueKey: String? {
        switch self {
        case .issue(let key), .openKey(let key): key
        case .section: nil
        }
    }
}

/// What a button or the Return key does.
enum PopoverCommand: Hashable, Sendable {
    case route(Route)
    /// "Try again": re-runs the identity probe and the search (⌘R).
    case tryAgain
    case refresh
    /// Expand or collapse a done-stage section (§2.7.11).
    case toggleSection(String)
}

struct CommandButton: Hashable, Sendable {
    let title: String
    let command: PopoverCommand
    /// The one prominent button of a statement is its default (Return).
    let isProminent: Bool
}

// MARK: - Header (E3, C1, E10)

enum StatusLineEmphasis: Hashable, Sendable {
    /// `.footnote` `.secondary`, one line, no symbol.
    case quiet
    /// Leading symbol, `.primary` semibold, up to 3 lines, with C1.
    case attention
}

/// C1 at the trailing end of the status line.
enum HeaderButton: Hashable, Sendable {
    case none
    /// "Refresh" (stale, failed past budget, move refresh failed).
    case refresh
    /// The state's fix button, "Open Settings", focused on the field the state names.
    case openSettings(SettingsFocus?)
    /// A small `ProgressView` in C1's slot while a refresh runs.
    case progress
}

/// E3: one sync condition at a time (§3 precedence).
struct StatusLine: Hashable, Sendable {
    var text: String
    /// Query rejected: Jira's first error message; rate limited: when JiraBar tries again.
    var detailText: String?
    var symbol: String?
    var emphasis: StatusLineEmphasis
    var button: HeaderButton
}

/// E10: the verdict, the largest type in the window; a heading for VoiceOver (A11Y-11).
struct AnchorContent: Hashable, Sendable {
    var text: String
    /// Loading without cache: a redacted placeholder bar, no shimmer.
    var isPlaceholder: Bool = false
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
}

/// The anchor's body and buttons, at the top of the list region (§2.2 order 4).
struct StatementContent: Hashable, Sendable {
    var kind: StatementKind
    var lines: [String]
    /// The prominent button first; it is the default (Return).
    var buttons: [CommandButton]

    var defaultButton: CommandButton? { buttons.first(where: \.isProminent) }
}

// MARK: - List (E4, E6, E8, E9)

/// The trailing item of a collapsed row: the due label (§4.4) or, in find results, the key (OD-V3).
enum RowTrailing: Hashable, Sendable {
    /// `isAlert`: overdue and in "Needs you", selected or not (§2.2 order 5, §8 Q13, §16).
    case due(text: String, isAlert: Bool)
    case key(String)
}

struct ListRow: Hashable, Sendable, Identifiable {
    var id: RowID
    /// The summary, or "Open {KEY} in Jira".
    var title: String
    /// `nil` for the "Open {KEY} in Jira" row.
    var stage: WorkflowStage?
    /// `chevron.up.2` for a not-done issue at a top priority (§2.5).
    var showsPriorityMark: Bool
    var marker: ChangeMarker?
    var trailing: RowTrailing?
    var isMovePending: Bool
    var transitions: [TransitionOption]
    /// Summary, key, the reason in words (or the due phrase), priority, status name, then the marker (§5).
    var accessibilityLabel: String

    var issueKey: String? { id.issueKey }
}

struct ListSection: Hashable, Sendable, Identifiable {
    var id: String
    /// `nil` for the headerless "Open {KEY} in Jira" section.
    var title: String?
    var count: Int
    var isNeedsYou: Bool
    /// Done-stage sections show the disclosure indicator and start collapsed (§2.7.11).
    var isDoneStage: Bool
    var isCollapsed: Bool
    /// Empty while collapsed.
    var rows: [ListRow]

    /// "Needs you, 2 issues", "Done, 4 issues" (A11Y-05).
    var accessibilityLabel: String {
        "\(title ?? ""), \(PopoverCopy.issues(count))"
    }
}

struct CappedNotice: Hashable, Sendable {
    let text: String
    let linkTitle: String
    let route: Route
}

// MARK: - The expanded row (E1, OD-V1)

struct IssueMetadata: Hashable, Sendable {
    let key: String
    let assignee: String
    let typeName: String
    let projectName: String
}

/// A move failure in place of lines 2 and 3 (§3 "Move failed" rows), never adding a line.
struct InlineMessage: Hashable, Sendable {
    let text: String
    /// Jira's first `errorMessages` line, when the body has one.
    let detailText: String?
}

/// The four fixed lines under the selected issue (§2.2 order 5).
struct ExpandedIssue: Hashable, Sendable {
    var key: String
    var summary: String
    /// Line 1: the status name, "Moving to {status}…" or "Moved. Refresh to see its new status."
    var statusText: String
    var isMovePending: Bool
    var transitions: [TransitionOption]
    /// E7 shows only when Jira offers transitions and no move is pending or awaiting a refresh.
    var showsMove: Bool
    var moveEnabled: Bool
    /// Line 1 trailing: "New", "Changed", or "Moved to {status}" for 4 s.
    var trailingWord: String?
    /// Line 2: the due phrase then the priority phrase.
    var reasonLine: String
    /// Line 3: "Changed in Jira {age}" or "Last change time not available".
    var changedLine: String
    /// Replaces lines 2 and 3 while a held move outcome applies.
    var inlineMessage: InlineMessage?
    var metadata: IssueMetadata
}

enum Expansion: Hashable, Sendable {
    case issue(ExpandedIssue)
    /// The "Open {KEY} in Jira" row, expanded: "This issue isn't among the issues shown here."
    case unlistedKey(key: String, line: String)

    var key: String {
        switch self {
        case .issue(let issue): issue.key
        case .unlistedKey(let key, _): key
        }
    }
}
