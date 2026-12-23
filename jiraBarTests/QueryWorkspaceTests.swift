import Foundation
import Testing

/// Settings DESIGN §6.2, RT-26 to RT-29 and the §2.6 storage rules: replacements, "Put back query",
/// Advanced and "needs a filter".
@Suite struct QueryWorkspaceTests {
    let orQuery = "assignee = currentUser() OR reporter = currentUser() ORDER BY updated DESC"
    let recentlyUpdated = "assignee = currentUser() AND updated >= \"-7d\" ORDER BY updated DESC"

    @Test("RT-26 a replaced query is named in full, survives facet changes, and is put back byte for byte")
    func replacedQuerySurvives() throws {
        var workspace = QueryWorkspace(stored: orQuery)
        #expect(workspace.reading == .asWritten(.orOrNot))
        workspace.start(from: .preset(.watching))
        let receipt = QueryReceipt.make(workspace: workspace, saveCheck: .none, siteHost: "acme.atlassian.net", format: .current)
        #expect(receipt.lead == "Now showing “Watching”.")
        #expect(receipt.replacedLine == "Replaced your query:")
        #expect(receipt.replacedQuery == orQuery)
        #expect(receipt.showsPutBack)

        var filter = try #require(workspace.filter)
        filter.watching = false
        workspace.setFacets(filter)
        filter.projects = ["ABC"]
        workspace.setFacets(filter)
        #expect(workspace.history.top?.text == orQuery)
        #expect(workspace.lead == nil)

        workspace.putBack()
        #expect(workspace.stored == orQuery)
        #expect(workspace.reading == .asWritten(.orOrNot))
        #expect(workspace.history.isEmpty)
        #expect(workspace.lead == .putBack(orQuery))
    }

    @Test("RT-27 put back walks back one replacement per press, by name")
    func putBackTwice() {
        var workspace = QueryWorkspace(stored: "")
        workspace.start(from: .preset(.recentlyUpdated))
        workspace.savedFilterNames = [10100: "Team sprint"]
        workspace.start(from: .savedFilter(10100))
        #expect(workspace.history.top?.name == "Recently updated")
        #expect(workspace.selection == .savedFilter(10100))

        workspace.putBack()
        #expect(workspace.stored == recentlyUpdated)
        #expect(workspace.selection == .preset(.recentlyUpdated))
        #expect(workspace.history.top?.name == "My open issues")
        let receipt = QueryReceipt.make(workspace: workspace, saveCheck: .none, siteHost: nil, format: .current)
        #expect(receipt.replacedLine == "Replaced “My open issues”.")

        workspace.putBack()
        #expect(workspace.stored == "")
        #expect(workspace.history.isEmpty)
        #expect(!QueryReceipt.make(workspace: workspace, saveCheck: .none, siteHost: nil, format: .current).showsPutBack)
    }

    @Test("RT-28 Advanced text with no condition is not stored; white space stores the defaults")
    func advancedWithoutCondition() {
        var workspace = QueryWorkspace(stored: recentlyUpdated)
        #expect(workspace.saveAdvanced("ORDER BY created DESC") == .needsFilter)
        #expect(workspace.stored == recentlyUpdated)
        #expect(workspace.needsFilter == .advanced)
        #expect(workspace.history.isEmpty)
        #expect(workspace.saveAdvanced("   ") == .saved)
        #expect(workspace.stored == "")
        #expect(workspace.needsFilter == nil)
    }

    @Test("RT-29a an Advanced edit replaces a preset and is put back")
    func advancedReplacesPreset() {
        var workspace = QueryWorkspace(stored: recentlyUpdated)
        #expect(workspace.saveAdvanced("assignee = currentUser() OR reporter = currentUser()") == .saved)
        #expect(workspace.history.top?.text == recentlyUpdated)
        let receipt = QueryReceipt.make(workspace: workspace, saveCheck: .none, siteHost: nil, format: .current)
        #expect(receipt.lead == "Using the query you typed under Advanced.")
        #expect(receipt.replacedLine == "Replaced “Recently updated”.")
        workspace.putBack()
        #expect(workspace.stored == recentlyUpdated)
        #expect(workspace.history.isEmpty)
    }

    @Test("RT-29b an Advanced edit replaces a query shown as written")
    func advancedReplacesAsWritten() {
        var workspace = QueryWorkspace(stored: orQuery)
        #expect(workspace.saveAdvanced("project = ABC") == .saved)
        #expect(workspace.stored == "project = ABC")
        let receipt = QueryReceipt.make(workspace: workspace, saveCheck: .none, siteHost: nil, format: .current)
        #expect(receipt.replacedQuery == orQuery)
        workspace.putBack()
        #expect(workspace.stored == orQuery)
        #expect(workspace.reading == .asWritten(.orOrNot))
    }

    @Test("RT-29c Advanced text equal to the stored text changes nothing")
    func advancedUnchanged() {
        var workspace = QueryWorkspace(stored: recentlyUpdated)
        #expect(workspace.saveAdvanced(recentlyUpdated) == .unchanged)
        #expect(workspace.history.isEmpty)
        #expect(workspace.lead == nil)
        var defaults = QueryWorkspace(stored: "")
        #expect(defaults.saveAdvanced(DefaultQuery.myOpenIssues) == .unchanged)
        #expect(defaults.stored == "")
    }

    @Test("A state that restricts nothing is shown but not stored")
    func needsAFilter() throws {
        var workspace = QueryWorkspace(stored: "")
        var filter = try #require(workspace.filter)
        filter.assignee = .anyone
        filter.status = .any
        workspace.setFacets(filter)
        #expect(workspace.stored == "")
        #expect(workspace.needsFilter == .builder)
        #expect(workspace.filter == filter)
        #expect(workspace.selection == .custom)
        filter.watching = true
        workspace.setFacets(filter)
        #expect(workspace.stored == "watcher = currentUser() ORDER BY updated DESC")
        #expect(workspace.needsFilter == nil)
    }

    @Test("Choosing what is already shown changes nothing")
    func sameChoiceIsNoReplacement() {
        var workspace = QueryWorkspace(stored: "")
        workspace.start(from: .preset(.myOpenIssues))
        #expect(workspace.history.isEmpty)
        #expect(workspace.lead == nil)
    }

    @Test("Removing the saved filter keeps the other facets")
    func removeSavedFilter() throws {
        var workspace = QueryWorkspace(stored: "filter = 10100 AND assignee = currentUser() ORDER BY updated DESC")
        workspace.removeSavedFilter()
        #expect(workspace.stored == "assignee = currentUser() ORDER BY updated DESC")
        #expect(workspace.history.isEmpty)
    }

    @Test("Pastes replace with a receipt; rejected pastes change nothing")
    func pastes() {
        let site = JiraEndpoints(instanceType: .cloud, orgName: "acme", jiraHost: "")
        var workspace = QueryWorkspace(stored: "")
        workspace.paste(PastedSearch.read("project = ABC AND sprint in openSprints()", site: site))
        #expect(workspace.stored == "project = ABC AND sprint in openSprints()")
        #expect(workspace.lead == .filledPartly(fromLink: false, kept: 1))
        let receipt = QueryReceipt.make(workspace: workspace, saveCheck: .none, siteHost: "acme.atlassian.net", format: .current)
        #expect(receipt.lead == "Filled the filters from your query. 1 condition the filters can't show is kept and listed above.")
        #expect(receipt.replacedLine == "Replaced “My open issues”.")

        workspace.paste(PastedSearch.read("https://other.atlassian.net/issues/?filter=10100", site: site))
        #expect(workspace.stored == "project = ABC AND sprint in openSprints()")
        let rejected = QueryReceipt.make(workspace: workspace, saveCheck: .none, siteHost: "acme.atlassian.net", format: .current)
        #expect(rejected.lead == "This saved filter is on other.atlassian.net, not acme.atlassian.net. Nothing changed.")

        workspace.paste(PastedSearch.read("https://acme.atlassian.net/issues/?filter=10100", site: site))
        #expect(workspace.stored == "filter = 10100 ORDER BY updated DESC")
        #expect(workspace.history.entries.count == 2)

        workspace.paste(PastedSearch.read("assignee = currentUser() OR watcher = currentUser()", site: site))
        #expect(workspace.reading == .asWritten(.orOrNot))
        #expect(workspace.lead == .usedAsWritten(fromLink: false))
    }

    @Test("Check results show after the replacement lines")
    func checkLines() {
        var workspace = QueryWorkspace(stored: "")
        workspace.start(from: .preset(.watching))
        let rejected = QueryReceipt.make(
            workspace: workspace, saveCheck: .rejected(["Field 'x' does not exist."]), siteHost: "acme.atlassian.net", format: .current
        )
        #expect(rejected.check?.text == "Jira didn't accept this query:")
        #expect(rejected.check?.isError == true)
        #expect(rejected.check?.messages == ["Field 'x' does not exist."])
        let unreachable = QueryReceipt.make(
            workspace: workspace, saveCheck: .notChecked(.unreachable), siteHost: "acme.atlassian.net", format: .current
        )
        #expect(unreachable.check?.text.hasPrefix("Saved. JiraBar couldn't reach acme.atlassian.net, so Jira hasn't checked it.") == true)
        #expect(QueryReceipt.make(workspace: workspace, saveCheck: .checking, siteHost: nil, format: .current).check?.text
            == "Saved · checking with Jira…")
    }
}
