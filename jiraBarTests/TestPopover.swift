import Foundation

/// Builds `PopoverInput` values around a fixed `now` (Tuesday 22 December 2026, 09:30, New York).
enum TestPopover {
    static let calendar = TestIssues.calendar("America/New_York")
    static let locale = Locale(identifier: "en_US")
    static let now: Date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 9, minute: 30)) ?? .distantPast

    static func minutesAgo(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }

    static func snapshot(
        _ issues: [IssueRecord],
        fetchedMinutesAgo: Double = 3,
        capped: Bool = false,
        total: Int? = nil
    ) -> IssueSnapshot {
        IssueSnapshot(
            issues: issues, fetchedAt: minutesAgo(fetchedMinutesAgo), isCapped: capped, totalMatching: total,
            querySignature: "q", accountSignature: "a", identityDigest: TestIssues.myDigest
        )
    }

    static func input(
        _ issues: [IssueRecord]? = nil,
        fetchedMinutesAgo: Double = 3,
        capped: Bool = false,
        total: Int? = nil,
        failure: SyncFailure? = nil,
        standing: SyncFailure? = nil,
        identity: IdentityState = .known(digest: TestIssues.myDigest),
        configuration: ConfigurationStatus = .ready,
        refreshing: Bool = false,
        authKind: JiraAuthKind = .cloudToken,
        site: String = "acme.atlassian.net",
        selection: RowID? = nil,
        findText: String = "",
        isFindOpen: Bool = false,
        expandedSections: Set<String> = [],
        markers: [String: ChangeMarker] = [:],
        moves: [String: MoveOutcome] = [:],
        now: Date = TestPopover.now
    ) -> PopoverInput {
        PopoverInput(
            sync: SyncState(
                snapshot: issues.map { snapshot($0, fetchedMinutesAgo: fetchedMinutesAgo, capped: capped, total: total) },
                isRefreshing: refreshing,
                lastAttemptAt: now,
                lastFailure: failure,
                standingRejection: standing,
                identity: identity,
                configuration: configuration
            ),
            authKind: authKind, site: site, refreshMinutes: 5, now: now, calendar: calendar, locale: locale,
            markers: markers, moves: moves, selection: selection, findText: findText,
            isFindOpen: isFindOpen, expandedSections: expandedSections
        )
    }

    static func summary(
        _ issues: [IssueRecord]? = nil,
        fetchedMinutesAgo: Double = 3,
        capped: Bool = false,
        total: Int? = nil,
        failure: SyncFailure? = nil,
        standing: SyncFailure? = nil,
        identity: IdentityState = .known(digest: TestIssues.myDigest),
        configuration: ConfigurationStatus = .ready,
        refreshing: Bool = false,
        authKind: JiraAuthKind = .cloudToken,
        selection: RowID? = nil,
        findText: String = "",
        isFindOpen: Bool = false,
        expandedSections: Set<String> = [],
        markers: [String: ChangeMarker] = [:],
        moves: [String: MoveOutcome] = [:],
        now: Date = TestPopover.now
    ) -> PopoverSummary {
        PopoverSummary.make(input(
            issues, fetchedMinutesAgo: fetchedMinutesAgo, capped: capped, total: total, failure: failure,
            standing: standing, identity: identity, configuration: configuration, refreshing: refreshing,
            authKind: authKind, selection: selection, findText: findText, isFindOpen: isFindOpen,
            expandedSections: expandedSections, markers: markers, moves: moves, now: now
        ))
    }

    /// Two issues need you (overdue and Highest; due today), one colleague's overdue issue, two ordinary ones.
    static let exceptions: [IssueRecord] = [
        TestIssues.issue("ABC-123", summary: "Fix login redirect loop after SSO timeout", status: "In Progress",
                         stage: .inProgress, priority: "Highest", dueInDays: -1, updated: minutesAgo(180),
                         transitions: [TransitionOption(id: "31", name: "Resolve", targetStatus: "Done")]),
        TestIssues.issue("OPS-88", summary: "Rotate staging certificates", dueInDays: 0),
        TestIssues.issue("WEB-42", summary: "Update cookie banner copy", assignee: TestIssues.colleague,
                         priority: "High", dueInDays: -2),
        TestIssues.issue("ABC-131", summary: "Migrate settings to grouped form", status: "In Progress", stage: .inProgress),
        TestIssues.issue("ABC-119", summary: "Remove legacy feature flags", status: "Done", stage: .done),
    ]

    /// Nothing needs you.
    static let allClear: [IssueRecord] = [
        TestIssues.issue("ABC-131", summary: "Migrate settings to grouped form", status: "In Progress", stage: .inProgress),
        TestIssues.issue("OPS-90", summary: "Archive build logs", priority: "Low", dueInDays: 9),
        TestIssues.issue("ABC-119", summary: "Remove legacy feature flags", status: "Done", stage: .done),
    ]
}
