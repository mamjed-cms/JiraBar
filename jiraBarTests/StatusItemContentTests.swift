import Foundation
import Testing

struct StatusItemContentTests {
    private let issues = TestPopover.exceptions

    private func item(
        _ issues: [IssueRecord]? = TestPopover.exceptions,
        fetchedMinutesAgo: Double = 3,
        capped: Bool = false,
        failure: SyncFailure? = nil,
        identity: IdentityState = .known(digest: TestIssues.myDigest),
        configuration: ConfigurationStatus = .ready
    ) -> StatusItemContent {
        TestPopover.summary(
            issues, fetchedMinutesAgo: fetchedMinutesAgo, capped: capped, failure: failure,
            identity: identity, configuration: configuration
        ).statusItem
    }

    @Test func countWhenSomethingNeedsYou() {
        let content = item()
        #expect(content.variant == .count)
        #expect(content.title == "2")
        #expect(content.showsExclamation == false)
        #expect(content.isDimmed == false)
        #expect(content.accessibilityLabel == "JiraBar, 2 issues need you, updated 3 minutes ago")
        #expect(content.accessibilityHelp == "Click to show issues. Control-click for commands.")
    }

    @Test func lowerBoundCountWhenCapped() {
        let content = item(capped: true)
        #expect(content.title == "2+")
        #expect(content.accessibilityLabel == "JiraBar, at least 2 issues need you, updated 3 minutes ago")
    }

    @Test func lowerBoundCountWhenAnUnrankedPriorityHidesAReason() {
        let content = item(issues + [TestIssues.issue("ABC-150", priority: "Urgent")])
        #expect(content.title == "2+")
    }

    @Test func markAloneOnlyWhenNothingNeedsYouIsVerified() {
        let content = item(TestPopover.allClear)
        #expect(content.variant == .markAlone)
        #expect(content.title == nil)
        #expect(content.isDimmed == false)
        #expect(content.accessibilityLabel == "JiraBar, nothing needs you, updated 3 minutes ago")
    }

    @Test func zeroPlusWhenCappedWithNoneFound() {
        let content = item(TestPopover.allClear, capped: true)
        #expect(content.variant == .noneFoundLowerBound)
        #expect(content.title == "0+")
        #expect(content.accessibilityLabel == "JiraBar, none of the 3 issues shown need you, more match your query, updated 3 minutes ago")
    }

    @Test func zeroPlusWhenAnUnrankedPriorityIsYours() {
        let content = item([TestIssues.issue("A-1", priority: "Urgent"), TestIssues.issue("A-2", priority: "Urgent")])
        #expect(content.title == "0+")
        #expect(content.accessibilityLabel == "JiraBar, nothing found that needs you, 2 of your issues use a priority JiraBar doesn't rank, updated 3 minutes ago")
    }

    @Test func zeroAloneNeverShows() {
        let contents = [
            item(TestPopover.allClear), item(TestPopover.allClear, capped: true), item([]), item(nil),
            item(nil, failure: .offline), item(TestPopover.allClear, fetchedMinutesAgo: 40),
        ]
        for content in contents {
            #expect(content.title != "0")
        }
    }

    @Test func failureWithinBudgetKeepsTheCountUndimmedAndNamesTheCause() {
        let content = item(failure: .offline)
        #expect(content.isDimmed == false)
        #expect(content.title == "2")
        #expect(content.accessibilityLabel == "JiraBar, 2 issues need you, offline, updated 3 minutes ago")
    }

    @Test func staleDimsAndKeepsTheCount() {
        let content = item(fetchedMinutesAgo: 40)
        #expect(content.variant == .dim)
        #expect(content.isDimmed)
        #expect(content.title == "2")
        #expect(content.accessibilityLabel == "JiraBar, 2 issues needed you as of 40 minutes ago, not current")
    }

    @Test func failedPastBudgetNamesOffline() {
        let content = item(fetchedMinutesAgo: 40, failure: .offline)
        #expect(content.isDimmed)
        #expect(content.accessibilityLabel == "JiraBar, 2 issues needed you as of 40 minutes ago, offline, not current")
    }

    @Test func loadingAndUnavailableAreDimWithNoCount() {
        let loading = item(nil)
        #expect(loading.isDimmed)
        #expect(loading.title == nil)
        #expect(loading.accessibilityLabel == "JiraBar, loading issues")
        let offline = item(nil, failure: .offline)
        #expect(offline.isDimmed)
        #expect(offline.title == nil)
    }

    @Test func identityCheckingDimsWithNoCount() {
        let content = item(identity: .checking(failures: 1))
        #expect(content.isDimmed)
        #expect(content.title == nil)
        #expect(content.accessibilityLabel == "JiraBar, checking your Jira account, issues not ranked yet")
    }

    @Test(arguments: [
        (SyncFailure.signInRejected(.unauthorized), "JiraBar, needs attention: Jira didn't accept your email and API token"),
        (.queryRejected(message: nil), "JiraBar, needs attention: Jira couldn't run your query"),
        (.invalidConfiguration, "JiraBar, needs attention: The Jira site address isn't valid"),
    ])
    func needsActionShowsExclamationUndimmed(failure: SyncFailure, label: String) {
        let content = item(failure: failure)
        #expect(content.variant == .needsAction)
        #expect(content.showsExclamation)
        #expect(content.isDimmed == false)
        #expect(content.title == nil)
        #expect(content.accessibilityLabel == label)
    }

    @Test func accountNotConfirmedAndUnconfiguredNeedAction() {
        let notConfirmed = item(identity: .notConfirmed(.probeFailures))
        #expect(notConfirmed.showsExclamation)
        #expect(notConfirmed.accessibilityLabel == "JiraBar, needs attention: couldn't confirm your Jira account")
        let unconfigured = item(nil, configuration: .missing([.site]))
        #expect(unconfigured.showsExclamation)
        #expect(unconfigured.accessibilityLabel == "JiraBar, needs attention: not set up")
    }

    @Test func needsActionBeatsDim() {
        let content = item(fetchedMinutesAgo: 60, failure: .signInRejected(.unauthorized))
        #expect(content.variant == .needsAction)
        #expect(content.isDimmed == false)
    }

    @Test func oneIssueIsSingular() {
        let content = item([TestIssues.issue("A-1", dueInDays: 0)])
        #expect(content.accessibilityLabel == "JiraBar, 1 issue needs you, updated 3 minutes ago")
    }
}
