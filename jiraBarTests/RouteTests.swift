import Foundation
import Testing

struct RouteTests {
    private let cloud = JiraEndpoints(instanceType: .cloud, orgName: "acme", jiraHost: "")
    private let invalid = JiraEndpoints(instanceType: .cloud, orgName: "evil.com/#", jiraHost: "")

    @Test func issueRoute() {
        #expect(Route.issue(key: "ABC-123").url(endpoints: cloud, jql: "")?.absoluteString == "https://acme.atlassian.net/browse/ABC-123")
    }

    @Test func searchAndCreateRoutes() {
        #expect(Route.searchResults.url(endpoints: cloud, jql: "project = ABC")?.absoluteString
            == "https://acme.atlassian.net/issues?jql=project%20%3D%20ABC")
        #expect(Route.createIssue.url(endpoints: cloud, jql: "")?.absoluteString
            == "https://acme.atlassian.net/secure/CreateIssue!default.jspa")
    }

    @Test func emptyQueryOpensMyOpenIssues() {
        let empty = Route.searchResults.url(endpoints: cloud, jql: " ")
        let defaultQuery = Route.searchResults.url(endpoints: cloud, jql: DefaultQuery.myOpenIssues)
        #expect(empty != nil)
        #expect(empty == defaultQuery)
    }

    @Test func helpNeedsNoConfiguration() {
        #expect(Route.help.url(endpoints: nil, jql: "")?.absoluteString == "https://github.com/mamjed-cms/JiraBar#readme")
        #expect(Route.help.url(endpoints: invalid, jql: "")?.absoluteString == "https://github.com/mamjed-cms/JiraBar#readme")
    }

    @Test func releasePage() throws {
        let page = try #require(URL(string: "https://github.com/mamjed-cms/JiraBar/releases/tag/v1.4"))
        #expect(Route.releasePage(page).url(endpoints: nil, jql: "") == page)
    }

    @Test(arguments: [Route.issue(key: "ABC-1"), .searchResults, .createIssue])
    func invalidConfigurationGivesNoURL(route: Route) {
        #expect(route.url(endpoints: invalid, jql: "x") == nil)
        #expect(route.url(endpoints: nil, jql: "x") == nil)
    }

    @Test func windowRoutesHaveNoURL() {
        #expect(Route.settings(focus: .query).url(endpoints: cloud, jql: "") == nil)
        #expect(Route.about.url(endpoints: cloud, jql: "") == nil)
        #expect(Route.settings(focus: nil).isBrowserRoute == false)
        #expect(Route.about.isBrowserRoute == false)
        #expect(Route.help.isBrowserRoute)
    }
}
