import Foundation

/// Why an issue can need you (§2.5 reasons table). Strength 1 is strongest.
enum NeedsYouReason: Hashable, Sendable {
    case overdue(days: Int)
    case dueToday
    case dueTomorrow
    case dueInTwoDays
    case topPriority(name: String)

    var strength: Int {
        switch self {
        case .overdue: 1
        case .dueToday: 2
        case .dueTomorrow: 3
        case .dueInTwoDays: 4
        case .topPriority: 5
        }
    }

    var isPriorityReason: Bool {
        if case .topPriority = self { true } else { false }
    }
}

/// One status-name group of the list (§2.2, order 4).
struct StageGroup: Hashable, Sendable, Identifiable {
    let statusName: String
    let stage: WorkflowStage
    var issues: [IssueRecord]

    var id: String { statusName }
}

/// A priority name JiraBar does not rank, and how many of your not-done issues use it (§2.5).
struct UnrankedPriority: Hashable, Sendable {
    let name: String
    let count: Int
}

/// Which default priority scheme the fetched issues use, for `{topPriorities}` in copy (§2.5).
enum PriorityScheme: Hashable, Sendable {
    case cloudDefault
    case serverDefault
    case mixedOrCustom
}

/// The ranked issue set: "Needs you" first, then stage groups. Each issue appears once.
struct RankedIssues: Hashable, Sendable {
    /// Your not-done issues with at least one reason, in "Needs you" order. Empty while the identity is not known.
    var needsYou: [IssueRecord]
    /// Every other issue, grouped by Jira status name, ordered by stage then name.
    var stageGroups: [StageGroup]
    /// Every reason that applies, strongest first, for every not-done issue that has one (yours or not).
    var reasons: [String: [NeedsYouReason]]
    var identityKnown: Bool
    var isCapped: Bool
    /// Unranked priority names on your not-done issues that are not in "Needs you", by name.
    var unranked: [UnrankedPriority]
    var scheme: PriorityScheme
    var issueCount: Int

    /// The count is a lower bound when the set is capped or an unranked priority hides a possible reason (§2.5a).
    var isLowerBound: Bool { isCapped || !unranked.isEmpty }

    /// Keys in list order: "Needs you" rows, then each stage group's rows.
    var listOrderKeys: [String] {
        needsYou.map(\.key) + stageGroups.flatMap { $0.issues.map(\.key) }
    }

    var needsYouKeys: Set<String> { Set(needsYou.map(\.key)) }

    static let empty = RankedIssues(
        needsYou: [], stageGroups: [], reasons: [:], identityKnown: false, isCapped: false,
        unranked: [], scheme: .mixedOrCustom, issueCount: 0
    )
}

/// The owner's "Needs you" rule (OD2, OD9, OD12): assigned to you, not done, and overdue, due within
/// the next 2 days, or at a top priority. Pure and Foundation-only.
enum NeedsYouPolicy {
    /// Today, tomorrow and the day after (OD9, A18).
    static let dueWindowDays = 2

    static let cloudDefaultNames: Set<String> = ["highest", "high", "medium", "low", "lowest"]
    static let serverDefaultNames: Set<String> = ["blocker", "critical", "major", "minor", "trivial"]

    static func priorityRank(_ name: String?) -> PriorityRank { PriorityRank(priorityName: name) }

    /// Every reason that applies on the local day `today`, strongest first. Done issues have none.
    static func reasons(for issue: IssueRecord, today: JiraDay) -> [NeedsYouReason] {
        guard !issue.stage.isDone else { return [] }
        var result: [NeedsYouReason] = []
        if let due = issue.due {
            let days = today.days(until: due)
            switch days {
            case ..<0: result.append(.overdue(days: -days))
            case 0: result.append(.dueToday)
            case 1: result.append(.dueTomorrow)
            case 2: result.append(.dueInTwoDays)
            default: break
            }
        }
        if issue.priorityRank == .top, let name = issue.priorityName {
            result.append(.topPriority(name: name.trimmingCharacters(in: .whitespacesAndNewlines)))
        }
        return result.sorted { $0.strength < $1.strength }
    }

    static func reasons(for issue: IssueRecord, now: Date, calendar: Calendar) -> [NeedsYouReason] {
        reasons(for: issue, today: JiraDay(containing: now, in: calendar))
    }

    /// Ranks fetched issues only (A12). `identityDigest` is `nil` while the identity is not known,
    /// which leaves "Needs you" empty and lists every issue by stage (OD7).
    static func rank(
        _ issues: [IssueRecord],
        identityDigest: String?,
        isCapped: Bool,
        today: JiraDay
    ) -> RankedIssues {
        var reasonsByKey: [String: [NeedsYouReason]] = [:]
        var needsYou: [IssueRecord] = []
        var others: [IssueRecord] = []
        var unrankedCounts: [String: Int] = [:]
        var unrankedOrder: [String] = []

        for issue in issues {
            let reasons = reasons(for: issue, today: today)
            if !reasons.isEmpty { reasonsByKey[issue.key] = reasons }
            let mine = issue.isAssigned(toIdentityDigest: identityDigest) == true
            if mine, !issue.stage.isDone, !reasons.isEmpty {
                needsYou.append(issue)
                continue
            }
            if mine, !issue.stage.isDone, issue.priorityRank == .unranked, let name = issue.priorityName {
                if unrankedCounts[name] == nil { unrankedOrder.append(name) }
                unrankedCounts[name, default: 0] += 1
            }
            others.append(issue)
        }

        needsYou.sort { lhs, rhs in
            needsYouOrder(lhs, rhs, reasons: reasonsByKey)
        }

        return RankedIssues(
            needsYou: needsYou,
            stageGroups: stageGroups(others),
            reasons: reasonsByKey,
            identityKnown: identityDigest != nil,
            isCapped: isCapped,
            unranked: unrankedOrder.map { UnrankedPriority(name: $0, count: unrankedCounts[$0] ?? 0) },
            scheme: scheme(of: issues),
            issueCount: issues.count
        )
    }

    static func rank(
        _ issues: [IssueRecord],
        identityDigest: String?,
        isCapped: Bool,
        now: Date,
        calendar: Calendar
    ) -> RankedIssues {
        rank(issues, identityDigest: identityDigest, isCapped: isCapped, today: JiraDay(containing: now, in: calendar))
    }

    /// Cloud default names only, Server default names only, or anything else (§2.5 `{topPriorities}`).
    static func scheme(of issues: [IssueRecord]) -> PriorityScheme {
        let names = Set(issues.compactMap { $0.priorityName?.lowercased() })
        let usesCloud = !names.isDisjoint(with: cloudDefaultNames)
        let usesServer = !names.isDisjoint(with: serverDefaultNames)
        switch (usesCloud, usesServer) {
        case (true, false): return .cloudDefault
        case (false, true): return .serverDefault
        default: return .mixedOrCustom
        }
    }

    // MARK: - Ordering

    /// Strongest reason, then earlier due date, then priority strength, then most recently changed, then key.
    private static func needsYouOrder(
        _ lhs: IssueRecord,
        _ rhs: IssueRecord,
        reasons: [String: [NeedsYouReason]]
    ) -> Bool {
        let lhsStrength = reasons[lhs.key]?.first?.strength ?? Int.max
        let rhsStrength = reasons[rhs.key]?.first?.strength ?? Int.max
        if lhsStrength != rhsStrength { return lhsStrength < rhsStrength }

        switch (lhs.due, rhs.due) {
        case let (l?, r?) where l != r: return l < r
        case (.some, nil): return true
        case (nil, .some): return false
        default: break
        }

        let lhsPriority = priorityStrength(lhs.priorityName)
        let rhsPriority = priorityStrength(rhs.priorityName)
        if lhsPriority != rhsPriority { return lhsPriority < rhsPriority }

        switch (lhs.updated, rhs.updated) {
        case let (l?, r?) where l != r: return l > r
        case (.some, nil): return true
        case (nil, .some): return false
        default: break
        }

        return lhs.key.localizedStandardCompare(rhs.key) == .orderedAscending
    }

    /// Highest and Blocker first, then High and Critical, then any other name, then none.
    private static func priorityStrength(_ name: String?) -> Int {
        switch name?.lowercased() {
        case "highest", "blocker": 0
        case "high", "critical": 1
        case nil: 3
        default: 2
        }
    }

    /// One group per Jira status name, ordered by stage then by name; issues keep the query's order.
    private static func stageGroups(_ issues: [IssueRecord]) -> [StageGroup] {
        var groups: [StageGroup] = []
        var indexByName: [String: Int] = [:]
        for issue in issues {
            if let index = indexByName[issue.statusName] {
                groups[index].issues.append(issue)
            } else {
                indexByName[issue.statusName] = groups.count
                groups.append(StageGroup(statusName: issue.statusName, stage: issue.stage, issues: [issue]))
            }
        }
        return groups.sorted { lhs, rhs in
            if lhs.stage.sectionOrder != rhs.stage.sectionOrder {
                return lhs.stage.sectionOrder < rhs.stage.sectionOrder
            }
            return lhs.statusName.localizedStandardCompare(rhs.statusName) == .orderedAscending
        }
    }
}
