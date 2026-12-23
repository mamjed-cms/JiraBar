import Testing

/// Settings DESIGN §6.2, PL-01 to PL-16: reading a pasted link or query locally.
@Suite struct PastedSearchTests {
    let cloud = JiraEndpoints(instanceType: .cloud, orgName: "acme", jiraHost: "")
    let server = JiraEndpoints(instanceType: .server, orgName: "", jiraHost: "https://jira.example.com")
    let serverWithPath = JiraEndpoints(instanceType: .server, orgName: "", jiraHost: "https://jira.example.com/jira")

    @Test("PL-01 a search link's jql")
    func searchLink() {
        #expect(PastedSearch.read("https://acme.atlassian.net/issues/?jql=project%20%3D%20ABC", site: cloud)
            == .jql("project = ABC", fromLink: true))
    }

    @Test("PL-02 a saved filter link")
    func filterLink() {
        #expect(PastedSearch.read("https://acme.atlassian.net/issues/?filter=10100", site: cloud) == .savedFilter(10100))
    }

    @Test("PL-03 jql wins over filter")
    func jqlWins() {
        #expect(PastedSearch.read("https://acme.atlassian.net/issues/?filter=10100&jql=project%20%3D%20ABC", site: cloud)
            == .jql("project = ABC", fromLink: true))
    }

    @Test("PL-04 any path on the site with a jql parameter")
    func browseLinkWithJQL() {
        #expect(PastedSearch.read("https://acme.atlassian.net/browse/ABC-1?jql=assignee%20%3D%20currentUser()", site: cloud)
            == .jql("assignee = currentUser()", fromLink: true))
    }

    @Test("PL-05 an older Server navigator link's jqlQuery")
    func navigatorLink() {
        #expect(PastedSearch.read("https://jira.example.com/secure/IssueNavigator.jspa?jqlQuery=project%3DABC", site: server)
            == .jql("project=ABC", fromLink: true))
    }

    @Test("PL-06 another site's link changes nothing")
    func otherSite() {
        #expect(PastedSearch.read("https://other.atlassian.net/issues/?jql=project%20%3D%20ABC", site: cloud)
            == .otherSite(host: "other.atlassian.net", isSavedFilter: false))
        #expect(PastedSearch.read("https://other.atlassian.net/issues/?filter=10100", site: cloud)
            == .otherSite(host: "other.atlassian.net", isSavedFilter: true))
    }

    @Test("PL-07 a link with no search", arguments: [
        "https://acme.atlassian.net/browse/ABC-1",
        "https://acme.atlassian.net/issues/?filter=-1",
        "https://acme.atlassian.net/issues/?filter=abc",
    ])
    func noSearch(link: String) {
        #expect(PastedSearch.read(link, site: cloud) == .noSearch)
    }

    @Test("PL-08 plain JQL")
    func plainJQL() {
        #expect(PastedSearch.read("assignee = currentUser() AND project = ABC", site: cloud)
            == .jql("assignee = currentUser() AND project = ABC", fromLink: false))
    }

    @Test("PL-09 prose is not JQL")
    func prose() {
        #expect(PastedSearch.read("hello world", site: cloud) == .notJiraText)
    }

    @Test("PL-10 host case and scheme are ignored; white space is trimmed")
    func caseAndWhiteSpace() {
        #expect(PastedSearch.read("HTTP://ACME.atlassian.net/issues/?jql=project%20%3D%20ABC", site: cloud)
            == .jql("project = ABC", fromLink: true))
        #expect(PastedSearch.read("  \n https://acme.atlassian.net/issues/?filter=10100 \t", site: cloud) == .savedFilter(10100))
        #expect(PastedSearch.read("  project = ABC  ", site: cloud) == .jql("project = ABC", fromLink: false))
    }

    @Test("PL-11 a Server context path must match")
    func contextPath() {
        #expect(PastedSearch.read("https://jira.example.com/jira/issues/?jql=project%20%3D%20ABC", site: serverWithPath)
            == .jql("project = ABC", fromLink: true))
        let other = PastedSearch.read("https://jira.example.com/other/issues/?jql=project%20%3D%20ABC", site: serverWithPath)
        guard case .otherSite(_, false) = other else {
            Testing.Issue.record("Expected .otherSite, got \(other)")
            return
        }
    }

    @Test("PL-12 prose with JQL words is not JQL", arguments: [
        "the build is in review",
        "I was in the standup, is it done?",
        "changed my mind",
    ])
    func proseWithJQLWords(text: String) {
        #expect(PastedSearch.read(text, site: cloud) == .notJiraText)
    }

    @Test("PL-13 no identifier field, or no value", arguments: ["= ABC", "in progress", "project ="])
    func incomplete(text: String) {
        #expect(PastedSearch.read(text, site: cloud) == .notJiraText)
    }

    @Test("PL-14 field, operator, value conditions", arguments: ["status was Done", "cf[10010] = 5", "\"Story Points\" > 3"])
    func conditions(text: String) {
        #expect(PastedSearch.read(text, site: cloud) == .jql(text, fromLink: false))
    }

    @Test("PL-15 no text", arguments: ["", "  \n\t "])
    func noText(text: String) {
        #expect(PastedSearch.read(text, site: cloud) == .noText)
    }

    @Test("PL-16 text that does not read whole as JQL")
    func notWhole() {
        #expect(PastedSearch.read("see project = ABC for details", site: cloud) == .notJiraText)
    }

    @Test("A plus in a link is a space, as in a form")
    func plusIsSpace() {
        #expect(PastedSearch.read("https://acme.atlassian.net/issues/?jql=project+%3D+ABC", site: cloud)
            == .jql("project = ABC", fromLink: true))
    }
}
