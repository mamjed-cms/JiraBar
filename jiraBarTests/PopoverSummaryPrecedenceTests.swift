import Foundation
import Testing

struct PopoverSummaryPrecedenceTests {
    private let issues = TestPopover.exceptions

    // MARK: - The six levels

    @Test func freshIsLevelSixAndUndimmed() {
        let summary = TestPopover.summary(issues)
        #expect(summary.condition.precedenceLevel == 6)
        #expect(summary.statusItem.isDimmed == false)
        #expect(summary.statusItem.title == "2")
    }

    @Test(arguments: [SyncFailure.offline, .hostUnreachable, .server(code: 503), .unreadable])
    func failureWithinBudgetIsLevelFiveAndUndimmed(failure: SyncFailure) {
        let summary = TestPopover.summary(issues, failure: failure)
        #expect(summary.condition == .failedWithinBudget(failure, fetchedAt: TestPopover.minutesAgo(3)))
        #expect(summary.statusItem.isDimmed == false)
        #expect(summary.statusItem.title == "2")
        #expect(summary.rail?.emphasis == .quiet)
        #expect(summary.rail?.symbol == nil)
    }

    @Test func staleIsLevelFourAndDimmedWithTheCountKept() {
        let summary = TestPopover.summary(issues, fetchedMinutesAgo: 25)
        #expect(summary.condition == .stale(fetchedAt: TestPopover.minutesAgo(25)))
        #expect(summary.statusItem.isDimmed)
        #expect(summary.statusItem.title == "2")
        #expect(summary.rail?.symbol == PopoverSymbols.stale)
        #expect(summary.rail?.button == .refreshLabelled)
    }

    @Test func failurePastBudgetIsLevelThreeAndDimmed() {
        let summary = TestPopover.summary(issues, fetchedMinutesAgo: 25, failure: .offline)
        #expect(summary.condition.precedenceLevel == 3)
        #expect(summary.statusItem.isDimmed)
        #expect(summary.rail?.symbol == PopoverSymbols.offline)
        #expect(summary.rail?.emphasis == .attention)
    }

    @Test func unconfiguredIsLevelTwoWithExclamation() {
        let summary = TestPopover.summary(nil, configuration: .missing([.site, .credential, .query]))
        #expect(summary.condition == .unconfigured([.site, .credential, .query]))
        #expect(summary.statusItem.showsExclamation)
        #expect(summary.statusItem.isDimmed == false)
        #expect(summary.rail == nil)
        #expect(summary.showsList == false)
        #expect(summary.showsFind == false)
    }

    @Test(arguments: [
        (SyncFailure.signInRejected(.unauthorized), SyncCondition.signInRejected(.unauthorized)),
        (.signInRejected(.refused), .signInRejected(.refused)),
        (.queryRejected(message: "Bad JQL"), .queryRejected(message: "Bad JQL")),
        (.invalidConfiguration, .invalidSite),
    ])
    func actionNeededIsLevelOneWithExclamation(failure: SyncFailure, condition: SyncCondition) {
        let summary = TestPopover.summary(issues, failure: failure)
        #expect(summary.condition == condition)
        #expect(summary.statusItem.showsExclamation)
        #expect(summary.statusItem.title == nil)
        #expect(summary.statusItem.isDimmed == false)
        #expect(summary.rail?.emphasis == .attention)
    }

    @Test func actionNeededOrderInsideLevelOne() {
        let summary = TestPopover.summary(issues, failure: .queryRejected(message: nil), standing: .signInRejected(.unauthorized))
        #expect(summary.condition == .signInRejected(.unauthorized))
        let notConfirmed = TestPopover.summary(issues, failure: .invalidConfiguration, identity: .notConfirmed(.probeFailures))
        #expect(notConfirmed.condition == .invalidSite)
    }

    // MARK: - The listed pairs

    @Test func staleWithSignInRejected() {
        let summary = TestPopover.summary(issues, fetchedMinutesAgo: 40, failure: .signInRejected(.unauthorized))
        #expect(summary.condition == .signInRejected(.unauthorized))
        #expect(summary.statusItem.variant == .needsAction)
        #expect(summary.rail?.button == .openSettings(.credential))
    }

    @Test func offlineWithinBudgetWithQueryRejected() {
        let summary = TestPopover.summary(issues, failure: .offline, standing: .queryRejected(message: "Field 'sprint' does not exist."))
        #expect(summary.condition == .queryRejected(message: "Field 'sprint' does not exist."))
        #expect(summary.statusItem.variant == .needsAction)
        #expect(summary.rail?.detailText == "Field 'sprint' does not exist.")
    }

    @Test func offlineWithinThenPastBudgetForOneSnapshot() {
        let within = TestPopover.summary(issues, fetchedMinutesAgo: 5, failure: .offline)
        let past = TestPopover.summary(issues, fetchedMinutesAgo: 5, failure: .offline, now: TestPopover.now.addingTimeInterval(15 * 60))
        #expect(within.condition.precedenceLevel == 5)
        #expect(within.statusItem.isDimmed == false)
        #expect(past.condition.precedenceLevel == 3)
        #expect(past.statusItem.isDimmed)
        #expect(past.statusItem.title == within.statusItem.title)
    }

    @Test func serverErrorWithinBudget() {
        let summary = TestPopover.summary(issues, failure: .server(code: 503))
        #expect(summary.rail?.text == "Jira returned an error (503) · updated 3 min. ago")
        #expect(summary.statusItem.variant == .count)
    }

    @Test func cappedWithStale() {
        let summary = TestPopover.summary(issues, fetchedMinutesAgo: 30, capped: true)
        #expect(summary.condition.precedenceLevel == 4)
        #expect(summary.statusItem.title == "2+")
        #expect(summary.statusItem.isDimmed)
        #expect(summary.cappedNotice != nil)
    }

    @Test func cappedWithOfflineWithinBudget() {
        let summary = TestPopover.summary(issues, capped: true, failure: .offline)
        #expect(summary.condition.precedenceLevel == 5)
        #expect(summary.statusItem.title == "2+")
        #expect(summary.statusItem.isDimmed == false)
        #expect(summary.sections.first?.headerText == "Needs you · 2 of the first 5")
    }

    @Test func identityCheckingWithStale() {
        let summary = TestPopover.summary(issues, fetchedMinutesAgo: 30, identity: .checking(failures: 1))
        #expect(summary.condition.precedenceLevel == 4)
        #expect(summary.statusItem.isDimmed)
        #expect(summary.statusItem.title == nil)
        #expect(summary.sections.contains(where: \.isNeedsYou) == false)
    }

    @Test func accountNotConfirmedWithCapped() {
        let summary = TestPopover.summary(issues, capped: true, identity: .notConfirmed(.probeFailures))
        #expect(summary.condition == .accountNotConfirmed(.probeFailures))
        #expect(summary.statusItem.variant == .needsAction)
        #expect(summary.sections.contains(where: \.isNeedsYou) == false)
        #expect(summary.cappedNotice != nil)
    }

    // MARK: - Refreshing and transient move outcomes

    @Test(arguments: [nil, SyncFailure.offline, .signInRejected(.unauthorized)])
    func refreshingAddsProgressToAnyCondition(failure: SyncFailure?) {
        let summary = TestPopover.summary(issues, failure: failure, refreshing: true)
        #expect(summary.rail?.button == .progress)
    }

    @Test func refreshingFreshReadsUpdating() {
        #expect(TestPopover.summary(issues, refreshing: true).rail?.text == "Updating…")
    }

    @Test func leftTheListNoticeReplacesOnlyLevelsFiveAndSix() {
        let moves: [String: MoveOutcome] = ["GONE-1": .succeeded(reportedStatus: "Done", stillListed: false)]
        #expect(TestPopover.summary(issues, moves: moves).rail?.text == "Moved GONE-1. It's no longer in your list.")
        #expect(TestPopover.summary(issues, failure: .offline, moves: moves).rail?.text == "Moved GONE-1. It's no longer in your list.")
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 30, moves: moves).rail?.text == "Last updated 30 min. ago")
    }

    @Test func movedRefreshFailedReplacesTheFailedWithinBudgetLine() {
        let moves: [String: MoveOutcome] = ["ABC-123": .succeededRefreshFailed]
        let summary = TestPopover.summary(issues, failure: .hostUnreachable, moves: moves)
        #expect(summary.rail?.text == "Moved ABC-123 · couldn't refresh")
        #expect(summary.rail?.button == .refreshLabelled)
    }

    // MARK: - Without cache

    @Test func loadingWithoutCacheIsDimWithNoCount() {
        let summary = TestPopover.summary(nil)
        #expect(summary.condition == .loading)
        #expect(summary.statusItem.isDimmed)
        #expect(summary.statusItem.title == nil)
        #expect(summary.detail == .placeholder)
        #expect(summary.placeholderRowCount == 3)
        #expect(summary.showsFind)
    }

    @Test(arguments: [SyncFailure.offline, .hostUnreachable, .server(code: 502), .unreadable])
    func unavailableWithoutCacheIsDimNeverZero(failure: SyncFailure) {
        let summary = TestPopover.summary(nil, failure: failure)
        #expect(summary.condition == .unavailable(failure))
        #expect(summary.statusItem.isDimmed)
        #expect(summary.statusItem.title == nil)
        #expect(summary.rail == nil)
        #expect(summary.showsList == false)
    }

    @Test(arguments: [SyncFailure.signInRejected(.unauthorized), .queryRejected(message: "x"), .invalidConfiguration])
    func unavailableWithoutCacheForAnActionShowsExclamation(failure: SyncFailure) {
        let summary = TestPopover.summary(nil, failure: failure)
        #expect(summary.statusItem.variant == .needsAction)
        #expect(summary.rail == nil)
        #expect(summary.showsList == false)
    }

    // MARK: - Statements and default buttons

    @Test func everyStatementNamesOneDefaultButtonOrNone() {
        let summaries = [
            TestPopover.summary(nil, configuration: .missing([.query])),
            TestPopover.summary([]),
            TestPopover.summary(nil, failure: .hostUnreachable),
            TestPopover.summary(issues, identity: .checking(failures: 0)),
            TestPopover.summary(issues, identity: .notConfirmed(.serverDoesNotReport), authKind: .serverToken),
            TestPopover.summary(issues, findText: "zebra"),
            TestPopover.summary(issues, selection: .openKey("ABC-140"), findText: "ABC-140"),
            TestPopover.summary(TestPopover.allClear),
        ]
        for summary in summaries {
            guard case .statement(let statement) = summary.detail else {
                Testing.Issue.record("Expected a statement for \(summary.condition)")
                continue
            }
            let prominentCount = statement.buttons.count(where: \.isProminent)
            #expect(prominentCount <= 1, "\(statement.title) has more than one prominent button")
            if !statement.buttons.isEmpty {
                #expect(statement.buttons.first?.isProminent == true, "\(statement.title) does not lead with its default")
                #expect(summary.defaultCommand == statement.defaultButton?.command)
            }
        }
    }

    @Test func returnOpensTheSelectedIssue() {
        let summary = TestPopover.summary(issues, selection: .issue("OPS-88"))
        #expect(summary.defaultCommand == .route(.issue(key: "OPS-88")))
    }

    @Test func defaultSelectionIsTheFirstNeedsYouIssue() {
        let summary = TestPopover.summary(issues)
        #expect(summary.selection == .issue("ABC-123"))
        #expect(summary.selectedIssue?.key == "ABC-123")
    }

    @Test func allClearHasNoSelectionAndNoDefault() {
        let summary = TestPopover.summary(TestPopover.allClear)
        #expect(summary.selection == nil)
        #expect(summary.defaultCommand == nil)
    }

    @Test func noMatchClearsTheSelection() {
        let summary = TestPopover.summary(issues, selection: .issue("ABC-123"), findText: "zebra")
        #expect(summary.selection == nil)
        #expect(summary.visibleRows.isEmpty)
        #expect(summary.defaultCommand == nil)
    }

    // MARK: - Announcements

    @Test func countChangeIsAnnouncedAndUnchangedRefreshIsSilent() {
        let before = TestPopover.summary(issues)
        let unchanged = TestPopover.summary(issues, fetchedMinutesAgo: 0)
        let after = TestPopover.summary(Array(issues.dropFirst()))
        #expect(PopoverSummary.changeAnnouncements(from: before, to: unchanged, userInitiated: false).isEmpty)
        #expect(PopoverSummary.changeAnnouncements(from: before, to: after, userInitiated: false) == ["1 issue needs you"])
    }

    @Test func backgroundFailureWithinBudgetIsSilentButAUserRefreshSpeaks() {
        let before = TestPopover.summary(issues)
        let failed = TestPopover.summary(issues, failure: .offline)
        #expect(PopoverSummary.changeAnnouncements(from: before, to: failed, userInitiated: false).isEmpty)
        #expect(PopoverSummary.changeAnnouncements(from: before, to: failed, userInitiated: true) == ["Offline · updated 3 min. ago"])
    }
}
