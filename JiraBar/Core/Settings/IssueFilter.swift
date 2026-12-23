import Foundation

/// The visual query builder's state (settings DESIGN §2.3, §6). It has no storage of its own: it is read
/// from and written to the existing `jql` string by `IssueFilterJQL` (OD-S1).
struct IssueFilter: Hashable, Sendable {
    enum Assignee: Hashable, Sendable, CaseIterable {
        case me
        case unassigned
        case anyone
    }

    enum Status: Hashable, Sendable, CaseIterable {
        case unresolved
        case toDo
        case inProgress
        case done
        case any
    }

    enum Due: Hashable, Sendable, CaseIterable {
        case any
        case overdue
        case next7Days
    }

    /// A saved filter, set only by "Start from" or paste (`filter = <id>`).
    var savedFilterID: Int? = nil
    var assignee: Assignee = .me
    var status: Status = .unresolved
    /// Ordered, unique values, as read (key, name or id) or as chosen (key).
    var projects: [String] = []
    var issueTypes: [String] = []
    var priorities: [String] = []
    var due: Due = .any
    var watching = false
    var reportedByMe = false
    var updatedInLast7Days = false
    /// Top-level conditions the facets cannot show, each exactly as written, in their original order.
    var keptConditions: [String] = []
    /// A sort other than `updated DESC`, exactly as written after `ORDER BY`.
    var keptSort: String? = nil

    /// "My open issues": writes `""`, which runs `DefaultQuery.myOpenIssues` (OD-Q3, OD-Q7).
    static let defaults = IssueFilter()

    /// The state every facet starts from when a query is read: no clause means "any".
    static let unrestricted = IssueFilter(assignee: .anyone, status: .any)

    /// A saved filter alone (§2.3): the filter's own issues.
    static func savedFilter(_ id: Int) -> IssueFilter {
        IssueFilter(savedFilterID: id, assignee: .anyone, status: .any)
    }

    /// True when the state restricts nothing, so the builder writes nothing (OD-Q12). A kept sort is not
    /// a restriction.
    var isUnrestricted: Bool {
        savedFilterID == nil
            && assignee == .anyone
            && status == .any
            && projects.isEmpty
            && issueTypes.isEmpty
            && priorities.isEmpty
            && due == .any
            && !watching
            && !reportedByMe
            && !updatedInLast7Days
            && keptConditions.isEmpty
    }

    /// True when something the facets cannot show is kept (conditions or a sort).
    var hasKeptParts: Bool { !keptConditions.isEmpty || keptSort != nil }
}
