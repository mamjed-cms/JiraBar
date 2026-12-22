import Foundation
import Testing

struct NeedsYouPolicyTests {
    private let today = TestIssues.today

    private func rank(_ issues: [IssueRecord], identity: String? = TestIssues.myDigest, capped: Bool = false) -> RankedIssues {
        NeedsYouPolicy.rank(issues, identityDigest: identity, isCapped: capped, today: today)
    }

    // MARK: - The OD9 window

    @Test(arguments: [
        (-4, NeedsYouReason.overdue(days: 4)),
        (-1, NeedsYouReason.overdue(days: 1)),
        (0, NeedsYouReason.dueToday),
        (1, NeedsYouReason.dueTomorrow),
        (2, NeedsYouReason.dueInTwoDays),
    ])
    func dueWindowTriggers(offset: Int, reason: NeedsYouReason) {
        let issue = TestIssues.issue("ABC-1", dueInDays: offset)
        #expect(NeedsYouPolicy.reasons(for: issue, today: today) == [reason])
        #expect(rank([issue]).needsYou.map(\.key) == ["ABC-1"])
    }

    @Test(arguments: [3, 4, 30])
    func dueBeyondTwoDaysDoesNotTrigger(offset: Int) {
        let issue = TestIssues.issue("ABC-1", dueInDays: offset)
        #expect(NeedsYouPolicy.reasons(for: issue, today: today).isEmpty)
        #expect(rank([issue]).needsYou.isEmpty)
    }

    @Test func localDayFollowsTheCalendarTimeZone() throws {
        // 23:30 on the 22nd in New York is already the 23rd in UTC.
        let issue = TestIssues.issue("ABC-1", dueInDays: 0)
        let moment = try #require(JiraDate.timestamp(from: "2026-12-23T04:30:00.000+0000"))
        let newYork = NeedsYouPolicy.reasons(for: issue, now: moment, calendar: TestIssues.calendar("America/New_York"))
        let utc = NeedsYouPolicy.reasons(for: issue, now: moment, calendar: TestIssues.calendar("UTC"))
        #expect(newYork == [.dueToday])
        #expect(utc == [.overdue(days: 1)])
    }

    @Test func midnightBoundaryMovesTheReason() throws {
        let issue = TestIssues.issue("ABC-1", dueInDays: 2)
        let calendar = TestIssues.calendar("Europe/Berlin")
        let beforeMidnight = try #require(JiraDate.timestamp(from: "2026-12-22T23:59:59.000+0100"))
        let afterMidnight = try #require(JiraDate.timestamp(from: "2026-12-23T00:00:00.000+0100"))
        #expect(NeedsYouPolicy.reasons(for: issue, now: beforeMidnight, calendar: calendar) == [.dueInTwoDays])
        #expect(NeedsYouPolicy.reasons(for: issue, now: afterMidnight, calendar: calendar) == [.dueTomorrow])
    }

    // MARK: - Who and what is excluded

    @Test func doneIssuesHaveNoReason() {
        let issue = TestIssues.issue("ABC-1", status: "Done", stage: .done, priority: "Highest", dueInDays: -3)
        #expect(NeedsYouPolicy.reasons(for: issue, today: today).isEmpty)
        #expect(rank([issue]).needsYou.isEmpty)
    }

    @Test func missingCategoryCountsAsNotDone() {
        let issue = TestIssues.issue("ABC-1", status: "Custom", stage: .unknown, dueInDays: 0)
        #expect(rank([issue]).needsYou.map(\.key) == ["ABC-1"])
    }

    @Test func colleaguesAndUnassignedNeverNeedYouButKeepTheirReason() {
        let theirs = TestIssues.issue("ABC-1", assignee: TestIssues.colleague, dueInDays: -2)
        let nobody = TestIssues.issue("ABC-2", assignee: nil, priority: "Highest")
        let ranked = rank([theirs, nobody])
        #expect(ranked.needsYou.isEmpty)
        #expect(ranked.reasons["ABC-1"] == [.overdue(days: 2)])
        #expect(ranked.reasons["ABC-2"] == [.topPriority(name: "Highest")])
        #expect(ranked.stageGroups.flatMap(\.issues).map(\.key) == ["ABC-1", "ABC-2"])
    }

    @Test func unknownIdentityLeavesNeedsYouEmpty() {
        let ranked = rank([TestIssues.issue("ABC-1", dueInDays: 0)], identity: nil)
        #expect(ranked.needsYou.isEmpty)
        #expect(ranked.identityKnown == false)
        #expect(ranked.stageGroups.count == 1)
    }

    // MARK: - Priority names

    @Test(arguments: ["Highest", "high", "BLOCKER", "Critical", " High "])
    func topPrioritiesTrigger(name: String) {
        let issue = TestIssues.issue("ABC-1", priority: name)
        #expect(NeedsYouPolicy.priorityRank(name) == .top)
        #expect(rank([issue]).needsYou.count == 1)
    }

    @Test(arguments: ["Medium", "Low", "Lowest", "Major", "Minor", "Trivial", "trivial"])
    func recognisedNonTopNamesNeverTrigger(name: String) {
        let ranked = rank([TestIssues.issue("ABC-1", priority: name)])
        #expect(NeedsYouPolicy.priorityRank(name) == .notTop)
        #expect(ranked.needsYou.isEmpty)
        #expect(ranked.isLowerBound == false)
    }

    @Test func emptyPriorityIsNone() {
        #expect(NeedsYouPolicy.priorityRank(nil) == PriorityRank.none)
        #expect(NeedsYouPolicy.priorityRank("  ") == PriorityRank.none)
    }

    @Test func unrankedNamesMakeTheCountALowerBound() {
        let ranked = rank([
            TestIssues.issue("ABC-1", priority: "Urgent"),
            TestIssues.issue("ABC-2", priority: "Urgent"),
            TestIssues.issue("ABC-3", priority: "P1"),
        ])
        #expect(ranked.needsYou.isEmpty)
        #expect(ranked.isLowerBound)
        #expect(ranked.unranked == [UnrankedPriority(name: "Urgent", count: 2), UnrankedPriority(name: "P1", count: 1)])
    }

    @Test func unrankedIssueWithADueReasonEntersNeedsYouAndIsCounted() {
        let ranked = rank([TestIssues.issue("ABC-1", priority: "Urgent", dueInDays: 1)])
        #expect(ranked.needsYou.map(\.key) == ["ABC-1"])
        #expect(ranked.isLowerBound == false)
    }

    @Test func unrankedNamesOnOthersIssuesDoNotMatter() {
        let ranked = rank([TestIssues.issue("ABC-1", assignee: TestIssues.colleague, priority: "Urgent")])
        #expect(ranked.isLowerBound == false)
    }

    // MARK: - Reasons and order

    @Test func allReasonsStrongestFirst() {
        let issue = TestIssues.issue("ABC-1", priority: "Highest", dueInDays: -1)
        #expect(NeedsYouPolicy.reasons(for: issue, today: today) == [.overdue(days: 1), .topPriority(name: "Highest")])
    }

    @Test func needsYouOrder() {
        let now = Date(timeIntervalSince1970: 1_797_931_800)
        let issues = [
            TestIssues.issue("ABC-9", priority: "High"),
            TestIssues.issue("ABC-8", priority: "Highest"),
            TestIssues.issue("ABC-7", dueInDays: 1),
            TestIssues.issue("ABC-6", dueInDays: -1),
            TestIssues.issue("ABC-5", dueInDays: -3),
            TestIssues.issue("ABC-4", dueInDays: 0, updated: now.addingTimeInterval(-3600)),
            TestIssues.issue("ABC-3", dueInDays: 0, updated: now),
            TestIssues.issue("ABC-10", priority: "Highest"),
        ]
        let keys = rank(issues).needsYou.map(\.key)
        // Overdue (earlier due first), today (most recently changed first), tomorrow, then priorities
        // (Highest before High, then key in natural order).
        #expect(keys == ["ABC-5", "ABC-6", "ABC-3", "ABC-4", "ABC-7", "ABC-8", "ABC-10", "ABC-9"])
    }

    @Test func cappedFlagIsCarried() {
        let ranked = rank([TestIssues.issue("ABC-1", dueInDays: 0)], capped: true)
        #expect(ranked.isCapped)
        #expect(ranked.isLowerBound)
    }

    // MARK: - Stage groups

    @Test func stageGroupsOrderByStageThenNameAndListEachIssueOnce() {
        let issues = [
            TestIssues.issue("A-1", status: "To Do", stage: .toDo),
            TestIssues.issue("A-2", status: "Done", stage: .done),
            TestIssues.issue("A-3", status: "In Review", stage: .inProgress),
            TestIssues.issue("A-4", status: "Backlog", stage: .toDo),
            TestIssues.issue("A-5", status: "In Progress", stage: .inProgress),
            TestIssues.issue("A-6", status: "Mystery", stage: .unknown),
            TestIssues.issue("A-7", status: "To Do", stage: .toDo, dueInDays: 0),
        ]
        let ranked = rank(issues)
        #expect(ranked.stageGroups.map(\.statusName) == ["In Progress", "In Review", "Backlog", "To Do", "Done", "Mystery"])
        #expect(ranked.listOrderKeys == ["A-7", "A-5", "A-3", "A-4", "A-1", "A-2", "A-6"])
        #expect(Set(ranked.listOrderKeys).count == issues.count)
    }

    @Test(arguments: [
        (["Highest", "Medium"], PriorityScheme.cloudDefault),
        (["Blocker", "Major"], PriorityScheme.serverDefault),
        (["Highest", "Major"], PriorityScheme.mixedOrCustom),
        (["Urgent"], PriorityScheme.mixedOrCustom),
    ])
    func priorityScheme(names: [String], scheme: PriorityScheme) {
        let issues = names.enumerated().map { TestIssues.issue("A-\($0.offset)", priority: $0.element) }
        #expect(NeedsYouPolicy.scheme(of: issues) == scheme)
    }
}
