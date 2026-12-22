import Foundation

/// Jira's status category drawn as a workflow stage (§2.3 stage symbols).
enum WorkflowStage: String, Codable, Sendable, CaseIterable {
    case inProgress
    case toDo
    case done
    case unknown

    /// Maps `status.statusCategory.key`: `new`, `indeterminate`, `done`; anything else is unknown.
    init(statusCategoryKey: String?) {
        switch statusCategoryKey?.lowercased() {
        case "new": self = .toDo
        case "indeterminate": self = .inProgress
        case "done": self = .done
        default: self = .unknown
        }
    }

    /// Section order in the list: in progress, to do, done, unknown (§2.2, order 4).
    var sectionOrder: Int {
        switch self {
        case .inProgress: 0
        case .toDo: 1
        case .done: 2
        case .unknown: 3
        }
    }

    /// A missing or unknown category counts as not done (§2.5, A2).
    var isDone: Bool { self == .done }
}

/// How the "Needs you" rule reads a priority name (§2.5, A5, OD12).
enum PriorityRank: String, Codable, Sendable {
    /// Highest, High, Blocker or Critical.
    case top
    /// One of the other Jira default names.
    case notTop
    /// Any other non-empty name: never triggers, and makes the count a lower bound.
    case unranked
    /// No priority.
    case none

    /// The Jira default names that count as top priority (OD2, OD12), lowercased.
    static let topNames: Set<String> = ["highest", "high", "blocker", "critical"]
    /// The other Jira default names, recognised as not top, lowercased.
    static let notTopNames: Set<String> = ["medium", "low", "lowest", "major", "minor", "trivial"]

    init(priorityName: String?) {
        let name = priorityName?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        if name.isEmpty {
            self = .none
        } else if Self.topNames.contains(name) {
            self = .top
        } else if Self.notTopNames.contains(name) {
            self = .notTop
        } else {
            self = .unranked
        }
    }
}

/// One of Jira's transitions for an issue, in Jira's order.
struct TransitionOption: Codable, Hashable, Sendable, Identifiable {
    let id: String
    /// The transition name shown in the Move menu.
    let name: String
    /// The target status name (`to.name`, P17), used in pending and failure copy.
    let targetStatus: String?
}

/// The assignee as JiraBar keeps it: a display name and a digest of the account identifier.
///
/// The plain `accountId` or username is never stored, so a cached snapshot holds no plain
/// identifier (A9, §6.4). Matching hashes the same way (`SignedInIdentity`).
struct IssueAssignee: Codable, Hashable, Sendable {
    let displayName: String
    /// SHA-256 of the Cloud `accountId`, or of the lowercased Server `name`.
    let identityDigest: String?
}

/// One issue from the search, in the shape the window and the ranking rule use (§6.2).
struct IssueRecord: Codable, Hashable, Sendable, Identifiable {
    var key: String
    var summary: String
    var statusName: String
    var stage: WorkflowStage
    var typeName: String
    var projectName: String
    var assignee: IssueAssignee?
    var priorityName: String?
    var due: JiraDay?
    /// Last changed in Jira (`fields.updated`, R1).
    var updated: Date?
    var transitions: [TransitionOption]

    var id: String { key }

    /// The project part of the key, uppercased: "ABC" for "ABC-123".
    var projectKey: String {
        key.split(separator: "-", maxSplits: 1).first.map { $0.uppercased() } ?? key.uppercased()
    }

    var priorityRank: PriorityRank { PriorityRank(priorityName: priorityName) }

    /// `nil` while the signed-in identity is not known.
    func isAssigned(toIdentityDigest digest: String?) -> Bool? {
        guard let digest else { return nil }
        return assignee?.identityDigest == digest
    }
}
