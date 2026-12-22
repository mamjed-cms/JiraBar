import Foundation
import Testing

struct PopoverSummaryCopyTests {
    private let issues = TestPopover.exceptions

    private func statement(_ summary: PopoverSummary) throws -> DetailStatement {
        guard case .statement(let statement) = summary.detail else {
            throw CopyTestError.notAStatement
        }
        return statement
    }

    private enum CopyTestError: Error { case notAStatement }

    // MARK: - Rail (§4.2)

    @Test func freshAndCappedRail() {
        #expect(TestPopover.summary(issues).rail?.text == "Updated 3 min. ago")
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 0.5).rail?.text == "Updated just now")
        #expect(TestPopover.summary(issues, capped: true).rail?.text == "Updated 3 min. ago · first 5 shown")
    }

    @Test(arguments: [
        (SyncFailure.offline, "Offline · updated 3 min. ago", "Offline · last updated 25 min. ago"),
        (.hostUnreachable, "Can't reach acme.atlassian.net · updated 3 min. ago", "Can't reach acme.atlassian.net · last updated 25 min. ago"),
        (.server(code: 503), "Jira returned an error (503) · updated 3 min. ago", "Jira returned an error (503) · last updated 25 min. ago"),
        (.unreadable, "Jira sent a response JiraBar couldn't read · updated 3 min. ago", "Jira sent a response JiraBar couldn't read · last updated 25 min. ago"),
    ])
    func failureRailWithinAndPastBudget(failure: SyncFailure, within: String, past: String) {
        #expect(TestPopover.summary(issues, failure: failure).rail?.text == within)
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25, failure: failure).rail?.text == past)
    }

    @Test func staleRail() {
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25).rail?.text == "Last updated 25 min. ago")
    }

    @Test(arguments: [
        (JiraAuthKind.cloudToken, SignInRejection.unauthorized, "Jira didn't accept your email and API token."),
        (.serverToken, .unauthorized, "Jira didn't accept your personal access token."),
        (.serverPassword, .anonymous, "Jira didn't accept your username and password."),
        (.serverToken, .refused, "Jira refused access."),
    ])
    func signInRejectedRailNamesTheCredential(kind: JiraAuthKind, rejection: SignInRejection, text: String) {
        #expect(TestPopover.summary(issues, failure: .signInRejected(rejection), authKind: kind).rail?.text == text)
    }

    @Test func actionRails() {
        #expect(TestPopover.summary(issues, failure: .queryRejected(message: nil)).rail?.text == "Jira couldn't run your query.")
        #expect(TestPopover.summary(issues, failure: .invalidConfiguration).rail?.text == "The Jira site address isn't valid.")
        let notConfirmed = TestPopover.summary(issues, identity: .notConfirmed(.serverDoesNotReport), authKind: .serverToken)
        #expect(notConfirmed.rail?.text == "JiraBar couldn't confirm your Jira account.")
        #expect(notConfirmed.rail?.button == .openSettings(.username))
    }

    @Test func loadingRail() {
        #expect(TestPopover.summary(nil).rail?.text == "Loading issues from acme.atlassian.net…")
    }

    // MARK: - Detail of an issue (§4.3)

    @Test func reasonLineShowsEveryReasonStrongestFirstThenTheMarker() {
        let summary = TestPopover.summary(issues, markers: ["ABC-123": .changed])
        #expect(summary.selectedIssue?.reasonLine == "Overdue by 1 day · Highest priority · Changed")
        #expect(summary.selectedIssue?.reasonSymbol == PopoverSymbols.overdue)
        #expect(summary.selectedIssue?.reasonSymbolIsAlert == true)
    }

    @Test func factsLineOmitsAPriorityTheReasonLineShows() {
        let summary = TestPopover.summary(issues)
        #expect(summary.selectedIssue?.factsLine == "Due Mon, Dec 21 · Changed in Jira 3 hr. ago")
        #expect(summary.selectedIssue?.metadata == IssueMetadata(key: "ABC-123", assignee: "Avery Quinn", typeName: "Task", projectName: "Project"))
    }

    @Test func colleaguesReasonLeadsTheFactsLineWithNoReasonLine() {
        let summary = TestPopover.summary(issues, selection: .issue("WEB-42"))
        #expect(summary.selectedIssue?.reasonLine == nil)
        #expect(summary.selectedIssue?.factsLine == "Overdue by 2 days · High priority · assigned to Sam Rivera · Due Sun, Dec 20 · Last change time not available")
    }

    @Test func unassignedReasonAndMarkerWord() {
        let issue = TestIssues.issue("OPS-91", assignee: nil, dueInDays: 0)
        let summary = TestPopover.summary([issue], selection: .issue("OPS-91"), markers: ["OPS-91": .new])
        #expect(summary.selectedIssue?.reasonLine == "New")
        #expect(summary.selectedIssue?.reasonSymbol == nil)
        #expect(summary.selectedIssue?.factsLine.hasPrefix("Due today · unassigned · ") == true)
        #expect(summary.selectedIssue?.metadata.assignee == "Unassigned")
    }

    @Test func nullFields() {
        let issue = TestIssues.issue("ABC-7", assignee: nil, priority: nil)
        let summary = TestPopover.summary([issue], selection: .issue("ABC-7"))
        #expect(summary.selectedIssue?.factsLine == "No due date · No priority · Last change time not available")
    }

    @Test func unrankedPriorityInTheFactsLine() {
        let issue = TestIssues.issue("ABC-7", priority: "Urgent")
        let summary = TestPopover.summary([issue], selection: .issue("ABC-7"))
        #expect(summary.selectedIssue?.factsLine == "No due date · Urgent priority · not ranked by JiraBar · Last change time not available")
    }

    // MARK: - Moves

    @Test func pendingMove() {
        let summary = TestPopover.summary(issues, moves: ["ABC-123": .pending(target: "Done")])
        #expect(summary.selectedIssue?.statusText == "Moving to Done…")
        #expect(summary.selectedIssue?.moveEnabled == false)
        #expect(summary.sections.first?.rows.first?.isMovePending == true)
        #expect(TestPopover.summary(issues, moves: ["ABC-123": .pending(target: nil)]).selectedIssue?.statusText == "Moving ABC-123…")
    }

    @Test func succeededMoves() {
        let stillListed = TestPopover.summary(issues, moves: ["ABC-123": .succeeded(reportedStatus: "In Review", stillListed: true)])
        #expect(stillListed.selectedIssue?.moveFootnote == "Moved to In Review")
        let refreshFailed = TestPopover.summary(issues, moves: ["ABC-123": .succeededRefreshFailed])
        #expect(refreshFailed.selectedIssue?.statusText == "Moved. Refresh to see its new status.")
        #expect(refreshFailed.selectedIssue?.moveEnabled == false)
    }

    @Test(arguments: [
        (MoveFailure.needsFields(target: "Done"), "Jira needs more details to move ABC-123 to Done. Open in Jira to finish.", true),
        (.needsFields(target: nil), "Jira needs more details to move ABC-123. Open in Jira to finish.", true),
        (.signInRejected, "Couldn't move ABC-123. Jira didn't accept your email and API token.", true),
        (.conflict, "Jira reported a conflicting change to ABC-123. Try the move again.", true),
        (.notAccepted(code: 400, message: "Transition is not valid."), "Jira didn't accept this move (400). Open in Jira to move it there.", true),
        (.notFound, "Jira couldn't find ABC-123, or you can't view it. Open in Jira to check.", true),
        (.offline, "Couldn't move ABC-123: you're offline. Move it again when you're connected.", true),
        (.lostContact, "JiraBar lost contact with acme.atlassian.net while moving ABC-123. Refresh to see its status.", false),
    ])
    func moveFailureCopy(failure: MoveFailure, text: String, moveEnabled: Bool) {
        let detail = TestPopover.summary(issues, moves: ["ABC-123": .failed(failure)]).selectedIssue
        #expect(detail?.inlineMessage?.text == text)
        #expect(detail?.moveEnabled == moveEnabled)
    }

    @Test func moveFailureExtras() {
        let notAccepted = TestPopover.summary(issues, moves: ["ABC-123": .failed(.notAccepted(code: 400, message: "Transition is not valid."))])
        #expect(notAccepted.selectedIssue?.inlineMessage?.detailText == "Transition is not valid.")
        let signIn = TestPopover.summary(issues, moves: ["ABC-123": .failed(.signInRejected)])
        #expect(signIn.selectedIssue?.inlineMessage?.button?.command == .route(.settings(focus: .credential)))
    }

    // MARK: - Statements (§4.3)

    @Test(arguments: [
        (["Medium"], ["Highest"], "Highest or High priority"),
        (["Major"], ["Blocker"], "Blocker or Critical priority"),
        (["Medium", "Major"], [String](), "Highest, High, Blocker or Critical priority"),
    ])
    func allClearScopeNamesTheScheme(mine: [String], theirs: [String], topPriorities: String) throws {
        let issues = mine.enumerated().map { TestIssues.issue("A-\($0.offset)", priority: $0.element) }
            + theirs.enumerated().map { TestIssues.issue("B-\($0.offset)", assignee: TestIssues.colleague, priority: $0.element) }
        let statement = try statement(TestPopover.summary(issues))
        #expect(statement.title == "Nothing needs you")
        #expect(statement.lines == [
            "None of the \(issues.count) issues from your query is assigned to you and overdue, due within 2 days, or at \(topPriorities).",
            "Select an issue to see its details.",
        ])
    }

    @Test func cappedAllClear() throws {
        let statement = try statement(TestPopover.summary(TestPopover.allClear, capped: true))
        #expect(statement.title == "Nothing needs you in the issues shown")
        #expect(statement.lines == ["None of the 3 issues shown is assigned to you and overdue, due within 2 days, or at Highest or High priority. More match your query in Jira."])
    }

    @Test func unrankedAllClear() throws {
        let issues = [TestIssues.issue("A-1", priority: "Urgent"), TestIssues.issue("A-2", priority: "Urgent"), TestIssues.issue("A-3", priority: "Low")]
        let statement = try statement(TestPopover.summary(issues))
        #expect(statement.title == "Nothing found that needs you")
        #expect(statement.lines.last == "JiraBar doesn't rank the priority “Urgent”, used by 2 of your issues.")
        #expect(PopoverCopy.unrankedLine([UnrankedPriority(name: "Urgent", count: 2), UnrankedPriority(name: "P1", count: 1)])
            == "JiraBar doesn't rank the priorities “Urgent” and “P1”, used by 3 of your issues.")
    }

    @Test func staleAllClearIsPastTense() throws {
        let statement = try statement(TestPopover.summary(TestPopover.allClear, fetchedMinutesAgo: 30))
        #expect(statement.title == "Nothing needed you when last updated")
        #expect(statement.lines.first?.contains("from your query was assigned") == true)
    }

    @Test func emptyQuery() throws {
        let summary = TestPopover.summary([])
        let statement = try statement(summary)
        #expect(statement.title == "Your query returns no issues")
        #expect(statement.lines == ["Change the query in Settings to see issues here."])
        #expect(statement.defaultButton?.command == .route(.settings(focus: .query)))
        #expect(summary.showsFind == false)
        #expect(summary.statusItem.variant == .markAlone)
    }

    @Test func unconfiguredNamesTheMissingParts() throws {
        let cloud = try statement(TestPopover.summary(nil, configuration: .missing([.site, .credential, .query])))
        #expect(cloud.title == "Connect JiraBar to Jira")
        #expect(cloud.lines == ["Add your Jira site, your email and API token, and a query in Settings."])
        let server = try statement(TestPopover.summary(nil, configuration: .missing([.credential]), authKind: .serverToken))
        #expect(server.lines == ["Add a personal access token in Settings."])
        #expect(server.defaultButton?.command == .route(.settings(focus: .credential)))
    }

    @Test(arguments: [
        (SyncFailure.offline, "You're offline", ["Try again"]),
        (.hostUnreachable, "Can't reach acme.atlassian.net", ["Try again", "Open Settings"]),
        (.server(code: 502), "Jira returned an error (502)", ["Try again"]),
        (.unreadable, "Jira sent a response JiraBar couldn't read", ["Try again"]),
        (.signInRejected(.unauthorized), "Jira didn't accept your email and API token", ["Open Settings"]),
        (.signInRejected(.refused), "Jira refused access", ["Open Settings"]),
        (.queryRejected(message: "Field 'sprint' does not exist."), "Jira couldn't run your query", ["Open Settings"]),
    ])
    func unavailableStatements(failure: SyncFailure, title: String, buttons: [String]) throws {
        let statement = try statement(TestPopover.summary(nil, failure: failure))
        #expect(statement.title == title)
        #expect(statement.buttons.map(\.title) == buttons)
    }

    @Test func identityStatements() throws {
        let checking = try statement(TestPopover.summary(issues, identity: .checking(failures: 1)))
        #expect(checking.title == "Checking which issues are yours")
        #expect(checking.buttons.map(\.title) == ["Try again"])
        let notConfirmed = try statement(TestPopover.summary(issues, identity: .notConfirmed(.probeFailures)))
        #expect(notConfirmed.title == "Can't tell which issues are yours")
        #expect(notConfirmed.buttons.map(\.title) == ["Open Settings", "Try again"])
        let serverToken = try statement(TestPopover.summary(issues, identity: .notConfirmed(.serverDoesNotReport), authKind: .serverToken))
        #expect(serverToken.lines == ["Your Jira server doesn't say who is signed in with this token. Add your Jira username in Settings so JiraBar can mark your issues."])
        #expect(serverToken.defaultButton?.command == .route(.settings(focus: .username)))
    }

    @Test func findStatements() throws {
        let noMatch = try statement(TestPopover.summary(issues, findText: "zebra"))
        #expect(noMatch.title == "No match")
        #expect(noMatch.lines == ["No issue here matches “zebra”. Press Esc to clear."])
        let loading = try statement(TestPopover.summary(nil, findText: "login"))
        #expect(loading.title == "Issues are still loading")
        let key = try statement(TestPopover.summary(issues, selection: .openKey("ABC-140"), findText: "ABC-140"))
        #expect(key.title == "ABC-140")
        #expect(key.lines == ["This issue isn't among the issues shown here."])
        #expect(key.defaultButton?.command == .route(.issue(key: "ABC-140")))
    }

    @Test func loadingOffersAKeyRow() {
        let summary = TestPopover.summary(nil, selection: .openKey("ABC-140"), findText: "abc-140")
        #expect(summary.visibleRows == [.openKey("ABC-140")])
        #expect(summary.defaultCommand == .route(.issue(key: "ABC-140")))
    }

    // MARK: - List (§4.4)

    @Test func sectionHeaders() {
        let summary = TestPopover.summary(issues)
        #expect(summary.sections.map(\.headerText) == ["Needs you · 2", "In Progress · 1", "To Do · 1", "Done · 1"])
        let server = TestPopover.summary(issues, capped: true, total: 23, authKind: .serverToken)
        #expect(server.sections.first?.headerText == "Needs you · 2 of 5 shown, 23 match")
    }

    @Test func cappedNotices() {
        #expect(TestPopover.summary(issues, capped: true).cappedNotice?.text == "Showing the first 5 issues. More match your query.")
        #expect(TestPopover.summary(issues, capped: true, total: 23).cappedNotice?.text == "Showing 5 of 23 issues. “Needs you” checks only these.")
        #expect(TestPopover.summary(issues).cappedNotice == nil)
    }

    @Test func rowLabelsAndReasons() throws {
        let summary = TestPopover.summary(issues, markers: ["ABC-123": .changed])
        let needsYou = try #require(summary.sections.first?.rows.first)
        #expect(needsYou.reasonLabel == "Overdue")
        #expect(needsYou.reasonSymbol == PopoverSymbols.overdue)
        #expect(needsYou.accessibilityLabel == "ABC-123, Fix login redirect loop after SSO timeout, In Progress, changed")
        #expect(needsYou.accessibilityValue == "Overdue by 1 day, Highest priority")

        let colleague = try #require(summary.sections.flatMap(\.rows).first { $0.key == "WEB-42" })
        #expect(colleague.reasonLabel == "Overdue")
        #expect(colleague.reasonSymbol == nil)
        #expect(colleague.reasonSymbolIsAlert == false)
    }

    @Test func findKeepsSectionsAndHidesEmptyOnes() {
        let summary = TestPopover.summary(issues, findText: "migrate")
        #expect(summary.sections.map(\.headerText) == ["In Progress · 1"])
    }

    @Test func unlistedKeyRowPlacement() {
        let known = TestPopover.summary(issues, findText: "ABC-140")
        #expect(known.sections.first?.rows.first?.title == "Open ABC-140 in Jira")
        #expect(known.sections.first?.rows.first?.accessibilityLabel == "Open ABC-140 in Jira, not in your list")
        let unknown = TestPopover.summary(issues + [TestIssues.issue("WEB-9", summary: "Handle UTF-8 filenames")], findText: "utf-8")
        #expect(unknown.sections.last?.rows.first?.title == "Open UTF-8 in Jira")
    }

    // MARK: - Announcements

    @Test func openAnnouncements() {
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25).openAnnouncement == "Issues last updated 25 minutes ago")
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25, failure: .offline).openAnnouncement == "You're offline. Showing issues from 25 minutes ago.")
        #expect(TestPopover.summary(nil).openAnnouncement == "Loading issues")
        #expect(TestPopover.summary(issues, identity: .checking(failures: 0)).openAnnouncement == "JiraBar is checking your Jira account")
        #expect(TestPopover.summary([]).openAnnouncement == "Your query returns no issues")
        #expect(TestPopover.summary(issues).openAnnouncement == nil)
    }
}
