import Foundation
import Testing

struct FixtureCatalogueTests {
    /// Every step of every fixture, as rendered at launch and after each Refresh.
    private static func renders(_ fixture: PreviewFixture) -> [(state: FixtureState, summary: PopoverSummary)] {
        let scenario = fixture.scenario
        var state = scenario.launchState()
        var result = [(state, scenario.summary(for: state))]
        for _ in 1..<scenario.steps.count {
            state = scenario.advance(state)
            result.append((state, scenario.summary(for: state)))
        }
        return result
    }

    @Test func catalogueHasEveryNamedFixture() {
        #expect(PreviewFixture.allCases.count == 75)
        #expect(Set(PreviewFixture.allCases.map(\.rawValue)).count == PreviewFixture.allCases.count)
    }

    @Test func everyMatrixRowHasAFixture() {
        let covered = PreviewFixture.allCases.reduce(into: Set<MatrixState>()) { $0.formUnion($1.scenario.covers) }
        let missing = Set(MatrixState.allCases).subtracting(covered)
        #expect(missing.isEmpty, "No fixture covers: \(missing.map(\.rawValue).sorted())")
    }

    @Test(arguments: PreviewFixture.allCases)
    func statusItemShowsTheExpectedVariantAtLaunch(fixture: PreviewFixture) {
        let scenario = fixture.scenario
        let summary = scenario.summary(for: scenario.launchState())
        #expect(summary.statusItem.variant == scenario.expectedStatusItem)
        #expect(summary.fixtureLabel == "Fixture · \(fixture.rawValue)")
    }

    /// O3 and R5 (§6.3): no cached render lacks an age, and the plain mark shows only when nothing
    /// needing you is verified (OD6).
    @Test(arguments: PreviewFixture.allCases)
    func acceptanceOverEveryFixture(fixture: PreviewFixture) {
        for (state, summary) in Self.renders(fixture) {
            if let snapshot = state.sync.snapshot, !snapshot.issues.isEmpty, summary.condition.precedenceLevel >= 3 {
                let line = summary.statusLine?.text ?? ""
                let lineHasAge = line.contains("ago") || line.contains("just now")
                let labelHasAge = summary.statusItem.accessibilityLabel.contains("ago")
                #expect(lineHasAge || labelHasAge, "\(fixture.rawValue): cached render without an age")
                if line.hasPrefix("Moved") == false {
                    #expect(lineHasAge, "\(fixture.rawValue): status line without an age: \(line)")
                }
            }
            if summary.statusItem.variant == .markAlone {
                #expect([5, 6].contains(summary.condition.precedenceLevel), "\(fixture.rawValue): plain mark while not current")
                #expect(state.sync.identity.isKnown, "\(fixture.rawValue): plain mark with the identity unknown")
                #expect(summary.ranked.needsYou.isEmpty)
                #expect(summary.ranked.isCapped == false)
                #expect(summary.ranked.unranked.isEmpty)
            }
            #expect(summary.statusItem.title != "0", "\(fixture.rawValue): a bare 0")
        }
    }

    @Test(arguments: PreviewFixture.allCases)
    func everyStatementNamesOneDefaultButton(fixture: PreviewFixture) {
        for (_, summary) in Self.renders(fixture) {
            guard let statement = summary.statement, !statement.buttons.isEmpty else { continue }
            let prominent = statement.buttons.filter(\.isProminent)
            #expect(prominent.count == 1, "\(fixture.rawValue): \(summary.anchor.text)")
            if summary.selection == nil {
                #expect(summary.defaultCommand == prominent.first?.command)
            }
        }
    }

    @Test(arguments: [PreviewFixture.offlineWithinBudget, .unreachableWithinBudget, .serverErrorWithinBudget,
                      .unreadableWithinBudget, .rateLimitedWithinBudget])
    func failureWithinBudgetBecomesDimOnceNowPassesTheBudget(fixture: PreviewFixture) {
        let scenario = fixture.scenario
        var state = scenario.launchState()
        #expect(scenario.summary(for: state).statusItem.isDimmed == false)
        state.now = state.now.addingTimeInterval(15 * 60)
        let later = scenario.summary(for: state)
        #expect(later.statusItem.isDimmed)
        #expect(later.condition.precedenceLevel == 3)
    }

    @Test func budgetCrossingStepsFromWithinToPast() {
        let renders = Self.renders(.offlineBudgetCrossing)
        #expect(renders.map(\.summary.condition.precedenceLevel) == [5, 3])
        #expect(renders.map(\.summary.statusItem.isDimmed) == [false, true])
    }

    // MARK: - Find fixtures

    @Test(arguments: [
        (PreviewFixture.findMatch, RowID?.some(.issue("ABC-123"))),
        (.findExactKey, .issue("ABC-123")),
        (.findUnlistedKey, .openKey("ABC-140")),
        (.findKeyShapedWord, .issue("ABC-1404")),
        (.findNoMatch, nil),
        (.loadingFindKey, .openKey("ABC-140")),
        (.loadingFindWords, nil),
    ])
    func findFixturesSelectByTheRule(fixture: PreviewFixture, selection: RowID?) {
        let scenario = fixture.scenario
        #expect(scenario.summary(for: scenario.launchState()).selection == selection)
    }

    // MARK: - Steps and scripted moves

    @Test func selectionFallbackCrossesTheSectionBoundary() {
        let renders = Self.renders(.selectionFallback)
        #expect(renders.map(\.summary.selection) == [.issue("WEB-57"), .issue("ABC-135")])
    }

    @Test func issueGoneSelectsTheRowInItsPlace() {
        #expect(Self.renders(.issueGone).map(\.summary.selection) == [.issue("ABC-128"), .issue("OPS-91")])
    }

    @Test func ownEditShowsNoChangedMarkerButAColleaguesDoes() {
        let renders = Self.renders(.markersSelfTouched)
        #expect(renders.last?.state.markers == ["WEB-57": .changed])
    }

    @Test func midnightRerankWithoutARequest() {
        let renders = Self.renders(.midnightRollover)
        #expect(renders.map { $0.summary.ranked.needsYou.map(\.key) } == [["WEB-61", "OPS-95"], ["WEB-61", "OPS-95", "ABC-141"]])
        #expect(renders[0].state.sync.snapshot == renders[1].state.sync.snapshot)
    }

    @Test func leftTheListMovesTheSelectionAndConfirmsInTheRail() {
        let summary = Self.renders(.moveSucceededLeftList)[0].summary
        #expect(summary.selection == .issue("WEB-57"))
        #expect(summary.statusLine?.text == "Moved ABC-131. It's no longer in your list.")
    }

    @Test func stillListedMoveReSortsTheRow() {
        let summary = Self.renders(.moveSucceededStillListed)[0].summary
        let section = summary.sections.first { $0.rows.contains { $0.id == .issue("ABC-131") } }
        #expect(section?.title == "In Review")
        #expect(summary.expandedIssue?.trailingWord == "Moved to In Review")
    }

    @Test("A move into a done-stage status expands its collapsed section and keeps the row selected and expanded")
    func moveIntoDoneExpandsItsSection() {
        let summary = Self.renders(.moveSucceededIntoDone)[0].summary
        let done = summary.sections.first { $0.id == "status:Done" }
        #expect(done?.isCollapsed == false)
        #expect(done?.rows.contains { $0.id == .issue("ABC-131") } == true)
        #expect(summary.selection == .issue("ABC-131"))
        #expect(summary.selectionSectionID == "status:Done")
        #expect(summary.expandedIssue?.trailingWord == "Moved to Done")
    }

    @Test func doneExpandedOpensWithItsTitleSelected() {
        let summary = Self.renders(.doneExpanded)[0].summary
        #expect(summary.selection == .section("status:Done"))
        #expect(summary.expansion == nil)
        #expect(summary.sections.first { $0.id == "status:Done" }?.isCollapsed == false)
        #expect(summary.defaultCommand == .toggleSection("status:Done"))
    }

    @Test("Every fixture with issues lists a done-stage section, collapsed unless it says otherwise")
    func everyFixtureWithIssuesHasACollapsedDoneSection() {
        for fixture in PreviewFixture.allCases where fixture != .doneExpanded && fixture != .moveSucceededIntoDone {
            let scenario = fixture.scenario
            let summary = scenario.summary(for: scenario.launchState())
            guard summary.showsList, scenario.findText.isEmpty, summary.condition != .loading else { continue }
            let done = summary.sections.filter(\.isDoneStage)
            #expect(!done.isEmpty, "\(fixture.rawValue): no done-stage section")
            let allCollapsed = done.allSatisfy(\.isCollapsed)
            #expect(allCollapsed, "\(fixture.rawValue): a done-stage section opened expanded")
        }
    }

    @Test func contextMenuMoveSelectsItsRowFirst() throws {
        let scenario = PreviewFixture.moveFromContextMenuFailed.scenario
        let launch = scenario.launchState()
        #expect(scenario.summary(for: launch).selection == .issue("ABC-123"))
        let done = try #require(PreviewFixtureIssues.fromToDo.last)
        let request = FixtureMoveRequest(key: "OPS-88", transition: done)
        #expect(scenario.summary(for: scenario.pending(request, in: launch)).expandedIssue?.statusText == "Moving to Done…")
        let moved = scenario.summary(for: scenario.applyMove(request, to: launch))
        #expect(moved.selection == .issue("OPS-88"))
        #expect(moved.expandedIssue?.inlineMessage?.text == "Jira needs more details to move OPS-88 to Done. Open in Jira to finish.")
    }

    @Test func moveSignInRejectedEscalatesTheStatusItem() {
        let summary = Self.renders(.moveSignInRejected)[0].summary
        #expect(summary.statusItem.variant == .needsAction)
        #expect(summary.expandedIssue?.inlineMessage?.text == "Couldn't move ABC-123. Jira didn't accept your email and API token.")
        #expect(summary.statusLine?.button == .openSettings(.credential))
    }

    // MARK: - Data safety

    @Test(arguments: PreviewFixture.allCases)
    func fixturesUseOnlyFictionalSites(fixture: PreviewFixture) {
        let site = fixture.scenario.site
        #expect(site == "acme.atlassian.net" || site == "jira.acme.example")
    }

    @Test func longStringsHitTheDeclaredLimits() throws {
        let issues = try #require(PreviewFixture.longStrings.scenario.steps.first?.sync.snapshot?.issues)
        #expect(issues.contains { $0.summary.count == 255 })
        #expect(issues.contains { $0.key.count == 17 })
    }

    @Test func veryManyHasTwoHundredIssues() {
        #expect(PreviewFixture.veryMany.scenario.steps.first?.sync.snapshot?.issues.count == 200)
    }
}
