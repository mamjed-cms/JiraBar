import Foundation
import Testing

/// §4 copy as `PopoverSummary` resolves it for revision 4: the header's status line and anchor, the
/// statement block, the rows, the expanded row, and the shared terms of the settings surface.
struct PopoverSummaryCopyTests {
    private let issues = TestPopover.exceptions

    private func statement(_ summary: PopoverSummary) throws -> StatementContent {
        try #require(summary.statement)
    }

    // MARK: - Status line (E3)

    @Test func freshAndCappedStatusLine() {
        #expect(TestPopover.summary(issues).statusLine?.text == "Updated 3 min. ago")
        #expect(TestPopover.summary(issues, capped: true).statusLine?.text == "Updated 3 min. ago · first 5 shown")
        let line = TestPopover.summary(issues).statusLine
        #expect(line?.emphasis == .quiet)
        #expect(line?.button == HeaderButton.none)
    }

    @Test(arguments: [
        (SyncFailure.offline, "Offline · updated 3 min. ago", "Offline · updated 25 min. ago"),
        (.hostUnreachable, "Can't reach acme.atlassian.net · updated 3 min. ago", "Can't reach acme.atlassian.net · updated 25 min. ago"),
        (.server(code: 503), "Jira had a problem (503) · updated 3 min. ago", "Jira had a problem (503) · updated 25 min. ago"),
        (.unreadable, "Jira sent a response JiraBar couldn't read · updated 3 min. ago", "Jira sent a response JiraBar couldn't read · updated 25 min. ago"),
        (.rateLimited(retryAt: TestPopover.now.addingTimeInterval(60)), "Jira asked JiraBar to slow down · updated 3 min. ago", "Jira asked JiraBar to slow down · updated 25 min. ago"),
    ])
    func failureLineWithinAndPastBudget(failure: SyncFailure, within: String, past: String) {
        let inside = TestPopover.summary(issues, failure: failure).statusLine
        #expect(inside?.text == within)
        #expect(inside?.emphasis == .quiet)
        #expect(inside?.symbol == nil)
        let outside = TestPopover.summary(issues, fetchedMinutesAgo: 25, failure: failure).statusLine
        #expect(outside?.text == past)
        #expect(outside?.emphasis == .attention)
        #expect(outside?.button == .refresh)
    }

    @Test func rateLimitedPastBudgetSaysWhenItTriesAgain() {
        let retryAt = TestPopover.now.addingTimeInterval(60)
        let line = TestPopover.summary(issues, fetchedMinutesAgo: 25, failure: .rateLimited(retryAt: retryAt)).statusLine
        #expect(line?.symbol == "clock")
        #expect(line?.detailText?.replacingOccurrences(of: "\u{202F}", with: " ") == "Trying again at 9:31 AM.")
    }

    @Test("Stale reads the shared term with the clock symbol and Refresh (cross-surface note 1)")
    func staleStatusLine() {
        let line = TestPopover.summary(issues, fetchedMinutesAgo: 25).statusLine
        #expect(line?.text == "Updated 25 min. ago")
        #expect(line?.symbol == "clock")
        #expect(line?.button == .refresh)
    }

    @Test(arguments: [
        (JiraAuthKind.cloudToken, SignInRejection.unauthorized, "Jira didn't accept your email and API token."),
        (.serverToken, .unauthorized, "Jira didn't accept your personal access token."),
        (.serverPassword, .anonymous, "Jira didn't accept your username and password."),
        (.serverToken, .refused, "Jira refused access."),
    ])
    func signInRejectedLineNamesTheCredential(kind: JiraAuthKind, rejection: SignInRejection, text: String) {
        let line = TestPopover.summary(issues, failure: .signInRejected(rejection), authKind: kind).statusLine
        #expect(line?.text == text)
        #expect(line?.button == .openSettings(.credential))
    }

    @Test func actionLines() {
        let query = TestPopover.summary(issues, failure: .queryRejected(message: "Field 'sprint' does not exist."))
        #expect(query.statusLine?.text == "Jira couldn't run your query.")
        #expect(query.statusLine?.detailText == "Field 'sprint' does not exist.")
        #expect(query.settingsFocus == .query)
        #expect(TestPopover.summary(issues, failure: .invalidConfiguration).statusLine?.text == "The Jira site address isn't valid.")
        let account = TestPopover.summary(issues, identity: .notConfirmed(.serverDoesNotReport))
        #expect(account.statusLine?.text == "JiraBar couldn't confirm your Jira account.")
        #expect(account.statusLine?.button == .openSettings(.username))
    }

    @Test("Refreshing keeps the line and puts progress in C1's slot; nothing reads Updating…")
    func refreshingLine() {
        let line = TestPopover.summary(issues, refreshing: true).statusLine
        #expect(line?.text == "Updated 3 min. ago")
        #expect(line?.button == .progress)
        #expect(PopoverCopy.refreshing == "Refreshing…")
    }

    @Test func loadingLine() {
        let summary = TestPopover.summary(nil, identity: .checking(failures: 0), refreshing: true)
        #expect(summary.statusLine?.text == "Loading issues from acme.atlassian.net…")
        #expect(summary.statusLine?.button == .progress)
        #expect(summary.anchor.isPlaceholder)
        #expect(summary.placeholderRowCount == 3)
    }

    // MARK: - Anchor (E10)

    @Test func anchorCountsAndTense() {
        #expect(TestPopover.summary(issues).anchor.text == "2 need you")
        #expect(TestPopover.summary(Array(issues.dropFirst())).anchor.text == "1 needs you")
        #expect(TestPopover.summary(issues, capped: true).anchor.text == "At least 2 need you")
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25).anchor.text == "2 needed you when last updated")
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25, capped: true).anchor.text == "At least 2 needed you when last updated")
        // Past tense under any condition once the data is past its budget (§3).
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 40, failure: .signInRejected(.unauthorized)).anchor.text
            == "2 needed you when last updated")
        #expect(TestPopover.summary(issues).statement == nil)
    }

    // MARK: - Rows (§2.2 order 5, §4.4, §5)

    @Test("No collapsed row carries the key outside find results (OD-V3)")
    func rowsCarryTheTrailingDueNotTheKey() throws {
        let summary = TestPopover.summary(issues, selection: .issue("ABC-131"))
        let rows = summary.sections.flatMap(\.rows)
        for row in rows {
            if case .key? = row.trailing { Testing.Issue.record("\(row.id) shows its key outside find") }
        }
        let overdue = try #require(summary.row(.issue("ABC-123")))
        #expect(overdue.trailing == .due(text: "1d late", isAlert: true))
        #expect(overdue.showsPriorityMark)
        #expect(summary.row(.issue("OPS-88"))?.trailing == .due(text: "Today", isAlert: false))
        // A colleague's overdue issue: plain secondary text, never red, outside "Needs you".
        #expect(summary.row(.issue("WEB-42"))?.trailing == .due(text: "2d late", isAlert: false))
        #expect(summary.row(.issue("WEB-42"))?.showsPriorityMark == true)
    }

    @Test("The selected overdue row keeps the Q13 badge form; the soft highlight never inverts it")
    func theSelectedRowKeepsTheOverdueForm() {
        let summary = TestPopover.summary(issues)
        #expect(summary.selection == .issue("ABC-123"))
        #expect(summary.row(.issue("ABC-123"))?.trailing == .due(text: "1d late", isAlert: true))
        // Still never outside "Needs you": a colleague's overdue issue stays plain.
        #expect(summary.row(.issue("WEB-42"))?.trailing == .due(text: "2d late", isAlert: false))
    }

    @Test func rowAccessibilityLabels() throws {
        let summary = TestPopover.summary(issues, markers: ["ABC-123": .changed])
        #expect(summary.row(.issue("ABC-123"))?.accessibilityLabel
            == "Fix login redirect loop after SSO timeout, ABC-123, overdue by 1 day, Highest priority, In Progress, changed")
        #expect(summary.row(.issue("ABC-119"))?.accessibilityLabel == nil, "done rows start collapsed")
        let expanded = TestPopover.summary(issues, expandedSections: ["status:Done"])
        let done = try #require(expanded.sections.first { $0.isDoneStage })
        #expect(done.rows.first?.accessibilityLabel == "Remove legacy feature flags, ABC-119, Done")
        #expect(done.accessibilityLabel == "Done, 1 issue")
    }

    @Test func markerDotOnRowsAndTheWordInTheExpansion() {
        let summary = TestPopover.summary(issues, markers: ["ABC-123": .changed, "OPS-88": .new])
        #expect(summary.row(.issue("OPS-88"))?.marker == .new)
        #expect(summary.expandedIssue?.trailingWord == "Changed")
    }

    // MARK: - Sections

    @Test func sectionTitlesCountsAndStageOrder() {
        let summary = TestPopover.summary(issues)
        #expect(summary.sections.map(\.title) == ["Needs you", "In Progress", "To Do", "Done"])
        #expect(summary.sections.map(\.count) == [2, 1, 1, 1])
        let done = summary.sections.last
        #expect(done?.isDoneStage == true)
        #expect(done?.isCollapsed == true)
        #expect(done?.rows.isEmpty == true)
        #expect(summary.visibleRows.last == .section("status:Done"))
    }

    @Test func doneStageSectionExpandsWhenAskedOrWhenFindMatchesIt() {
        let expanded = TestPopover.summary(issues, expandedSections: ["status:Done"])
        #expect(expanded.sections.last?.isCollapsed == false)
        #expect(expanded.visibleRows.suffix(2) == [.section("status:Done"), .issue("ABC-119")])
        let found = TestPopover.summary(issues, findText: "legacy")
        #expect(found.sections.map(\.title) == ["Done"])
        #expect(found.sections.first?.isCollapsed == false)
    }

    @Test func cappedNotices() {
        #expect(TestPopover.summary(issues, capped: true, total: 23).cappedNotice?.text
            == "Showing 5 of 23 issues. “Needs you” checks only these.")
        #expect(TestPopover.summary(issues, capped: true).cappedNotice?.text == "Showing the first 5 issues. More match your query.")
        #expect(TestPopover.summary(issues).cappedNotice == nil)
    }

    // MARK: - The expanded row (E1)

    @Test func expandedLinesForAnIssueThatNeedsYou() throws {
        let issue = try #require(TestPopover.summary(issues).expandedIssue)
        #expect(issue.key == "ABC-123")
        #expect(issue.statusText == "In Progress")
        #expect(issue.showsMove)
        #expect(issue.reasonLine == "Overdue by 1 day · Highest priority")
        #expect(issue.changedLine == "Changed in Jira 3 hr. ago")
        #expect(issue.metadata == IssueMetadata(key: "ABC-123", assignee: "Avery Quinn", typeName: "Task", projectName: "Project"))
    }

    @Test func expandedLinesStateTheFactsForOtherIssues() throws {
        let colleague = try #require(TestPopover.summary(issues, selection: .issue("WEB-42")).expandedIssue)
        #expect(colleague.reasonLine == "Overdue by 2 days · High priority")
        let plain = try #require(TestPopover.summary(issues, selection: .issue("ABC-131")).expandedIssue)
        #expect(plain.reasonLine == "No due date · Medium priority")
        #expect(plain.changedLine == "Last change time not available")
        #expect(plain.showsMove == false)
    }

    @Test func nullFields() throws {
        let bare = TestIssues.issue("ABC-150", assignee: nil, priority: nil)
        let issue = try #require(TestPopover.summary([bare], selection: .issue("ABC-150")).expandedIssue)
        #expect(issue.reasonLine == "No due date · No priority")
        #expect(issue.changedLine == "Last change time not available")
        #expect(issue.metadata.assignee == "Unassigned")
    }

    @Test func unrankedPriorityOnLineTwo() throws {
        let urgent = TestIssues.issue("ABC-150", priority: "Urgent")
        let issue = try #require(TestPopover.summary([urgent], selection: .issue("ABC-150")).expandedIssue)
        #expect(issue.reasonLine == "No due date · Urgent priority, not ranked by JiraBar")
    }

    @Test func pendingMove() throws {
        let issue = try #require(TestPopover.summary(issues, moves: ["ABC-123": .pending(target: "Done")]).expandedIssue)
        #expect(issue.statusText == "Moving to Done…")
        #expect(issue.isMovePending)
        #expect(issue.showsMove == false)
        #expect(TestPopover.summary(issues, moves: ["ABC-123": .pending(target: nil)]).expandedIssue?.statusText == "Moving ABC-123…")
        #expect(TestPopover.summary(issues, moves: ["ABC-123": .pending(target: nil)]).row(.issue("ABC-123"))?.isMovePending == true)
    }

    @Test func succeededMoves() {
        let still = TestPopover.summary(issues, moves: ["ABC-123": .succeeded(reportedStatus: "In Review", stillListed: true)])
        #expect(still.expandedIssue?.trailingWord == "Moved to In Review")
        let refreshFailed = TestPopover.summary(issues, failure: .hostUnreachable, moves: ["ABC-123": .succeededRefreshFailed])
        #expect(refreshFailed.expandedIssue?.statusText == "Moved. Refresh to see its new status.")
        #expect(refreshFailed.expandedIssue?.showsMove == false)
        #expect(refreshFailed.statusLine?.text == "Moved ABC-123 · couldn't refresh")
        #expect(refreshFailed.statusLine?.button == .refresh)
    }

    @Test(arguments: [
        (MoveFailure.needsFields(target: "Done"), "Jira needs more details to move ABC-123 to Done. Open in Jira to finish.", true),
        (.signInRejected, "Couldn't move ABC-123. Jira didn't accept your email and API token.", true),
        (.conflict, "Jira reported a conflicting change to ABC-123. Try the move again.", true),
        (.notAccepted(code: 400, message: nil), "Jira didn't accept this move (400). Open in Jira to move it there.", true),
        (.notFound, "Jira couldn't find ABC-123, or you can't view it. Open in Jira to see it.", true),
        (.offline, "Couldn't move ABC-123: you're offline. Move it again when you're connected.", true),
        (.lostContact, "JiraBar lost contact with acme.atlassian.net while moving ABC-123. Refresh to see its status.", false),
    ])
    func moveFailuresReplaceLinesTwoAndThree(failure: MoveFailure, text: String, moveEnabled: Bool) throws {
        let issue = try #require(TestPopover.summary(issues, moves: ["ABC-123": .failed(failure)]).expandedIssue)
        #expect(issue.inlineMessage?.text == text)
        #expect(issue.moveEnabled == moveEnabled)
    }

    @Test func notAcceptedCarriesJirasFirstMessage() {
        let summary = TestPopover.summary(issues, moves: ["ABC-123": .failed(.notAccepted(code: 400, message: "Not available."))])
        #expect(summary.expandedIssue?.inlineMessage?.detailText == "Not available.")
    }

    // MARK: - Statements (§4.3)

    @Test(arguments: [
        ("Medium", "Low", "Highest or High priority"),
        ("Major", "Minor", "Blocker or Critical priority"),
        ("Medium", "Major", "Highest, High, Blocker or Critical priority"),
    ])
    func allClearScopeNamesTheScheme(mine: String, theirs: String, topPriorities: String) throws {
        let records = [
            TestIssues.issue("ABC-1", priority: mine),
            TestIssues.issue("OPS-1", assignee: TestIssues.colleague, priority: theirs),
        ]
        let summary = TestPopover.summary(records)
        #expect(summary.anchor.text == "Nothing needs you")
        #expect(try statement(summary).lines == ["None of the 2 issues from your query is assigned to you and overdue, due within 2 days, or at \(topPriorities)."])
        #expect(summary.selection == nil)
        #expect(summary.defaultCommand == nil)
    }

    @Test func cappedAllClear() throws {
        let summary = TestPopover.summary(TestPopover.allClear, capped: true)
        #expect(summary.anchor.text == "Nothing needs you in the issues shown")
        #expect(try statement(summary).lines.first?.hasPrefix("None of the 3 issues shown is assigned to you") == true)
    }

    @Test func unrankedAllClear() throws {
        let urgent = TestPopover.allClear + [TestIssues.issue("ABC-140", priority: "Urgent")]
        let summary = TestPopover.summary(urgent)
        #expect(summary.anchor.text == "Nothing found that needs you")
        #expect(try statement(summary).lines.last == "JiraBar doesn't rank the priority “Urgent”, used by 1 of your issues.")
    }

    @Test func staleAllClearIsPastTense() throws {
        let summary = TestPopover.summary(TestPopover.allClear, fetchedMinutesAgo: 25)
        #expect(summary.anchor.text == "Nothing needed you when last updated")
        #expect(try statement(summary).lines.first?.contains("was assigned to you") == true)
    }

    @Test func emptyQuery() throws {
        let summary = TestPopover.summary([])
        #expect(summary.anchor.text == "Your query returns no issues")
        #expect(try statement(summary).lines == ["Change the query in Settings to see issues here."])
        #expect(summary.defaultCommand == .route(.settings(focus: .query)))
        #expect(summary.showsList == false)
        #expect(summary.findAvailable == false)
    }

    @Test func unconfiguredNamesTheMissingParts() throws {
        let summary = TestPopover.summary(nil, identity: .checking(failures: 0), configuration: .missing([.site, .credential]))
        #expect(summary.anchor.text == "Connect JiraBar to Jira")
        #expect(try statement(summary).lines == ["Add your Jira site and your email and API token in Settings."])
        #expect(summary.statusLine == nil)
        #expect(summary.defaultCommand == .route(.settings(focus: .site)))
    }

    @Test(arguments: [
        (SyncFailure.offline, "You're offline", ["JiraBar loads your issues when you're connected."], ["Try again"]),
        (.hostUnreachable, "Can't reach acme.atlassian.net", ["Make sure the site address in Settings is right, or try again."], ["Try again", "Open Settings"]),
        (.server(code: 500), "Jira had a problem (500)", ["Try again in a few minutes."], ["Try again"]),
        (.unreadable, "Jira sent a response JiraBar couldn't read", ["Try again in a few minutes."], ["Try again"]),
        (.rateLimited(retryAt: TestPopover.now.addingTimeInterval(120)), "Jira asked JiraBar to slow down", ["Trying again at 9:32 AM."], ["Try again"]),
        (.signInRejected(.unauthorized), "Jira didn't accept your email and API token", ["Fix your sign-in in Settings."], ["Open Settings"]),
        (.signInRejected(.refused), "Jira refused access", ["Fix your sign-in in Settings."], ["Open Settings"]),
        (.queryRejected(message: "Bad JQL."), "Jira couldn't run your query", ["Bad JQL."], ["Open Settings"]),
        (.invalidConfiguration, "The Jira site address isn't valid", ["Fix the site address in Settings."], ["Open Settings"]),
    ])
    func unavailableStatements(failure: SyncFailure, title: String, lines: [String], buttons: [String]) throws {
        let summary = TestPopover.summary(nil, failure: failure, identity: .checking(failures: 0))
        #expect(summary.anchor.text == title)
        let block = try statement(summary)
        #expect(block.lines.map { $0.replacingOccurrences(of: "\u{202F}", with: " ") } == lines)
        #expect(block.buttons.map(\.title) == buttons)
        #expect(summary.statusLine == nil)
        #expect(summary.showsList == false)
    }

    @Test func identityStatements() throws {
        let checking = TestPopover.summary(issues, identity: .checking(failures: 1))
        #expect(checking.anchor.text == "Checking which issues are yours")
        #expect(try statement(checking).buttons.map(\.title) == ["Try again"])
        #expect(checking.sections.contains(where: \.isNeedsYou) == false)
        #expect(checking.selection == nil)
        let notConfirmed = TestPopover.summary(issues, identity: .notConfirmed(.probeFailures))
        #expect(notConfirmed.anchor.text == "Can't tell which issues are yours")
        #expect(try statement(notConfirmed).lines.first?.hasSuffix("Fix your sign-in in Settings.") == true)
        #expect(try statement(notConfirmed).buttons.map(\.title) == ["Open Settings", "Try again"])
    }

    @Test("No instruction says check (cross-surface note 6)")
    func noCheckInstructions() {
        let lines = [PopoverCopy.fixSignInLine, PopoverCopy.unreachableLine, PopoverCopy.invalidSiteLine,
                     PopoverCopy.notConfirmedLine, PopoverCopy.moveFailure(.notFound, key: "A-1", site: "s", kind: .cloudToken).text]
        for line in lines { #expect(!line.lowercased().contains("check"), "\(line)") }
    }

    // MARK: - Find (§2.7.7)

    @Test func findReplacesTheAnchorAndShowsTheKey() throws {
        let summary = TestPopover.summary(issues, findText: "login", isFindOpen: true)
        #expect(summary.isFindOpen)
        #expect(summary.row(.issue("ABC-123"))?.trailing == .key("ABC-123"))
        #expect(summary.statement == nil)
    }

    @Test func findStatements() throws {
        let none = TestPopover.summary(issues, findText: "zebra")
        #expect(try statement(none).lines == ["No issue here matches “zebra”. Press Esc to clear."])
        #expect(none.selection == nil)
        #expect(none.defaultCommand == nil)
        let loading = TestPopover.summary(nil, identity: .checking(failures: 0), refreshing: true, findText: "login")
        #expect(try statement(loading).lines == ["Issues are still loading. Type an issue key, such as ABC-123, to open it now."])
    }

    @Test func loadingOffersAKeyRow() {
        let summary = TestPopover.summary(nil, identity: .checking(failures: 0), refreshing: true,
                                          selection: .openKey("ABC-140"), findText: "ABC-140")
        #expect(summary.visibleRows == [.openKey("ABC-140")])
        #expect(summary.expansion == .unlistedKey(key: "ABC-140", line: "This issue isn't among the issues shown here."))
        #expect(summary.defaultCommand == .route(.issue(key: "ABC-140")))
    }

    // MARK: - Announcements

    @Test func openAnnouncements() {
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25).openAnnouncement == "Issues updated 25 minutes ago")
        #expect(TestPopover.summary(issues, fetchedMinutesAgo: 25, failure: .offline).openAnnouncement
            == "You're offline. Showing issues from 25 minutes ago.")
        #expect(TestPopover.summary(nil, identity: .checking(failures: 0), refreshing: true).openAnnouncement == "Loading issues")
        #expect(TestPopover.summary(issues, identity: .checking(failures: 0)).openAnnouncement == "JiraBar is checking your Jira account")
    }
}
