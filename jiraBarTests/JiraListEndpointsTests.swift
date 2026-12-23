import Foundation
import Testing

/// Settings DESIGN §2.4: the list routes, their payloads, and list ordering.
@Suite struct JiraListEndpointsTests {
    let cloud = JiraEndpoints(instanceType: .cloud, orgName: "acme", jiraHost: "")
    let server = JiraEndpoints(instanceType: .server, orgName: "", jiraHost: "https://jira.example.com/jira/")

    @Test func cloudRoutes() {
        #expect(cloud.projectsURL()?.absoluteString
            == "https://acme.atlassian.net/rest/api/3/project/search?orderBy=name&maxResults=100")
        #expect(cloud.projectsURL(query: "mob app", keys: ["ABC", "MOB"])?.absoluteString
            == "https://acme.atlassian.net/rest/api/3/project/search?orderBy=name&maxResults=100&query=mob%20app&keys=ABC&keys=MOB")
        #expect(cloud.issueTypesURL?.absoluteString == "https://acme.atlassian.net/rest/api/3/issuetype")
        #expect(cloud.prioritiesURL(startAt: 50)?.absoluteString
            == "https://acme.atlassian.net/rest/api/3/priority/search?maxResults=50&startAt=50")
        #expect(cloud.favouriteFiltersURL?.absoluteString == "https://acme.atlassian.net/rest/api/3/filter/favourite")
        #expect(cloud.filterURL(id: 10100)?.absoluteString == "https://acme.atlassian.net/rest/api/3/filter/10100")
        #expect(cloud.statusCategoriesURL?.absoluteString == "https://acme.atlassian.net/rest/api/3/statuscategory")
        #expect(cloud.host == "acme.atlassian.net")
    }

    @Test func serverRoutes() {
        #expect(server.projectsURL(query: "ignored")?.absoluteString == "https://jira.example.com/jira/rest/api/2/project")
        #expect(server.issueTypesURL?.absoluteString == "https://jira.example.com/jira/rest/api/2/issuetype")
        #expect(server.prioritiesURL()?.absoluteString == "https://jira.example.com/jira/rest/api/2/priority")
        #expect(server.favouriteFiltersURL?.absoluteString == "https://jira.example.com/jira/rest/api/2/filter/favourite")
        #expect(server.filterURL(id: 7)?.absoluteString == "https://jira.example.com/jira/rest/api/2/filter/7")
        #expect(server.serverMyselfURL?.absoluteString == "https://jira.example.com/jira/rest/api/2/myself")
        #expect(server.host == "jira.example.com")
    }

    @Test func invalidConfigurationBuildsNothing() {
        let bad = JiraEndpoints(instanceType: .cloud, orgName: "evil.com/#", jiraHost: "")
        #expect(bad.projectsURL() == nil)
        #expect(bad.favouriteFiltersURL == nil)
        #expect(cloud.filterURL(id: 0) == nil)
    }

    @Test func projectPageDecodesAndOrders() throws {
        let json = #"{"values":[{"id":"2","key":"WEB","name":"Web Platform"},{"id":"1","key":"AND","name":""},{"id":"3","key":"web","name":"Dup"}],"isLast":false,"total":250}"#
        let page = try JSONDecoder().decode(JiraProjectPage.self, from: Data(json.utf8))
        #expect(page.isLast == false)
        let items = FacetListOrder.projects(page.values)
        #expect(items.map(\.name) == ["AND", "Web Platform"])
        #expect(items.map(\.value) == ["AND", "WEB"])
    }

    @Test func namesAreUniqueCaseInsensitively() throws {
        let json = #"[{"id":"1","name":"Bug"},{"id":"2","name":"bug"},{"id":"3","name":"Story"}]"#
        let types = try JSONDecoder().decode([JiraNamedDto].self, from: Data(json.utf8))
        #expect(FacetListOrder.issueTypes(types).map(\.name) == ["Bug", "Story"])
        let priorities = [JiraNamedDto(id: "1", name: "Highest"), JiraNamedDto(id: "2", name: "High"), JiraNamedDto(id: "3", name: "HIGH")]
        #expect(FacetListOrder.priorities(priorities).map(\.name) == ["Highest", "High"])
    }

    @Test func valuesMatchByKeyThenNameThenID() {
        let items = [FacetItem(value: "MOB", name: "Mobile App", detail: "MOB", id: "10001")]
        #expect(FacetListOrder.match("mob", in: items, kind: .projects)?.id == "10001")
        #expect(FacetListOrder.match("Mobile App", in: items, kind: .projects)?.id == "10001")
        #expect(FacetListOrder.match("10001", in: items, kind: .projects)?.id == "10001")
        #expect(FacetListOrder.match("XYZ", in: items, kind: .projects) == nil)
    }

    @Test func summaries() {
        #expect(FacetSummary.text([], kind: .projects) == "Any project")
        #expect(FacetSummary.text(["Mobile App"], kind: .projects) == "Mobile App")
        #expect(FacetSummary.text(["Mobile App", "Web"], kind: .projects) == "Mobile App, Web")
        #expect(FacetSummary.text(["A", "B", "C"], kind: .issueTypes) == "A and 2 more")
    }

    @Test func myselfAndFilters() throws {
        let me = try JSONDecoder().decode(JiraMyselfDto.self, from: Data(#"{"accountId":"5b10"}"#.utf8))
        #expect(me.accountId == "5b10")
        let filters = try JSONDecoder().decode([JiraFilterDto].self, from: Data(#"[{"id":"2","name":"b"},{"id":"1","name":"A"}]"#.utf8))
        #expect(FacetListOrder.filters(filters).map(\.id) == ["1", "2"])
    }

    @Test func limitParsing() {
        #expect(ResultLimit.parse(" 25 ") == 25)
        #expect(ResultLimit.parse("0") == nil)
        #expect(ResultLimit.parse("-3") == nil)
        #expect(ResultLimit.parse("2.5") == nil)
        #expect(ResultLimit.parse("") == nil)
        #expect(ResultLimit.parse("١٢") == nil)
    }

    @Test func middleTruncation() {
        #expect(SettingsCopy.middleTruncated("acme.atlassian.net") == "acme.atlassian.net")
        let long = String(repeating: "a", count: 30) + String(repeating: "b", count: 30)
        let cut = SettingsCopy.middleTruncated(long)
        #expect(cut.count == 40)
        #expect(cut.hasPrefix("aaaa") && cut.hasSuffix("bbbb") && cut.contains("…"))
    }
}
