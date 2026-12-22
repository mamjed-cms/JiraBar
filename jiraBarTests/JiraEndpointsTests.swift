import Foundation
import Testing

@Suite struct JiraEndpointsTests {
    private func cloud(_ org: String = "acme") -> JiraEndpoints {
        JiraEndpoints(instanceType: .cloud, orgName: org, jiraHost: "")
    }
    private func server(_ host: String) -> JiraEndpoints {
        JiraEndpoints(instanceType: .server, orgName: "", jiraHost: host)
    }

    @Test func cloudEndpoints() {
        let e = cloud()
        #expect(e.baseURL?.absoluteString == "https://acme.atlassian.net")
        #expect(e.apiVersion == "3")
        #expect(e.searchURL?.absoluteString == "https://acme.atlassian.net/rest/api/3/search/jql")
        #expect(e.myselfURL?.absoluteString == "https://acme.atlassian.net/rest/api/3/myself")
        #expect(e.transitionsURL(issueKey: "AB-1")?.absoluteString == "https://acme.atlassian.net/rest/api/2/issue/AB-1/transitions")
        #expect(e.browseURL(issueKey: "AB-1")?.absoluteString == "https://acme.atlassian.net/browse/AB-1")
        #expect(e.createIssueURL?.absoluteString == "https://acme.atlassian.net/secure/CreateIssue!default.jspa")
    }

    @Test(arguments: ["https://jira.example.com", "https://jira.example.com/", "https://jira.example.com///", "  https://jira.example.com/  "])
    func serverTrailingSlashes(host: String) {
        let e = server(host)
        #expect(e.baseURL?.absoluteString == "https://jira.example.com")
        #expect(e.apiVersion == "2")
        #expect(e.searchURL?.absoluteString == "https://jira.example.com/rest/api/2/search")
        #expect(e.serverSearchURL?.absoluteString == "https://jira.example.com/rest/api/2/search")
    }

    @Test func serverTransitionsAndCreateIssue() {
        let e = server("https://jira.example.com/")
        #expect(e.transitionsURL(issueKey: "SRV-7")?.absoluteString == "https://jira.example.com/rest/api/2/issue/SRV-7/transitions")
        #expect(e.createIssueURL?.absoluteString == "https://jira.example.com/secure/CreateIssue!default.jspa")
    }

    @Test func serverContextPathIsKept() {
        let e = server("http://host:8080/jira/")
        #expect(e.searchURL?.absoluteString == "http://host:8080/jira/rest/api/2/search")
        #expect(e.browseURL(issueKey: "X-9")?.absoluteString == "http://host:8080/jira/browse/X-9")
    }

    @Test(arguments: ["", "jira.example.com", "ftp://jira.example.com", "https://", "https://h.com?x=1", "https://h.com#frag"])
    func invalidServerHostIsNil(host: String) {
        let e = server(host)
        #expect(e.baseURL == nil)
        #expect(e.searchURL == nil)
        #expect(e.createIssueURL == nil)
    }

    @Test(arguments: ["", "evil.com/#", "a.b", "a b", "acme\n", "acme/", "ac@me", "über"])
    func invalidOrgNameIsNil(org: String) {
        let e = cloud(org)
        #expect(e.baseURL == nil)
        #expect(e.searchURL == nil)
        #expect(e.transitionsURL(issueKey: "AB-1") == nil)
        #expect(e.searchResultsURL(jql: "x") == nil)
    }

    @Test(arguments: ["acme", "Acme-2", "a"])
    func validOrgName(org: String) {
        #expect(cloud(org).baseURL?.host == "\(org).atlassian.net")
    }

    @Test func searchPathDiffersByInstance() {
        #expect(cloud().searchPath == "search/jql")
        #expect(server("https://h.com").searchPath == "search")
    }

    @Test func jqlIsFullyEscaped() throws {
        let url = try #require(cloud().searchResultsURL(jql: "project = A & b=c + d # e/f"))
        #expect(url.absoluteString == "https://acme.atlassian.net/issues?jql=project%20%3D%20A%20%26%20b%3Dc%20%2B%20d%20%23%20e%2Ff")
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.queryItems?.count == 1)
        #expect(components.queryItems?.first?.value == "project = A & b=c + d # e/f")
    }

    @Test func emptyJqlStillProducesURL() {
        #expect(cloud().searchResultsURL(jql: "")?.absoluteString == "https://acme.atlassian.net/issues?jql=")
    }

    @Test func issueKeyIsEncodedAsOneSegment() {
        let url = cloud().transitionsURL(issueKey: "AB-1/../x?y#z")
        #expect(url?.absoluteString == "https://acme.atlassian.net/rest/api/2/issue/AB-1%2F..%2Fx%3Fy%23z/transitions")
        #expect(cloud().transitionsURL(issueKey: "") == nil)
        #expect(cloud().browseURL(issueKey: "") == nil)
    }
}
