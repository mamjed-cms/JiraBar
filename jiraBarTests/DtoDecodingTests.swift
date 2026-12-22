import Foundation
import Testing

@Suite struct DtoDecodingTests {
    private let decoder = JSONDecoder()

    @Test func cloudSearch() throws {
        let json = """
        {"isLast": false, "nextPageToken": "abc", "issues": [
          {"id": "1", "key": "AB-1", "fields": {
            "summary": "Fix it",
            "status": {"name": "To Do", "iconUrl": "https://x.atlassian.net/icon.png"},
            "issuetype": {"name": "Bug"},
            "project": {"name": "Alpha"},
            "assignee": {"displayName": "Jane", "accountId": "5"}}}]}
        """
        let response = try decoder.decode(JiraResponse.self, from: Data(json.utf8))
        #expect(response.isLast == false)
        let issue = try #require(response.issues?.first)
        #expect(issue.key == "AB-1")
        #expect(issue.fields.status.iconUrl?.absoluteString == "https://x.atlassian.net/icon.png")
        #expect(issue.fields.assignee?.displayName == "Jane")
        #expect(issue.fields.assignee?.name == nil)
    }

    @Test func serverSearch() throws {
        let json = """
        {"startAt": 0, "maxResults": 10, "total": 1, "issues": [
          {"key": "SRV-7", "fields": {
            "summary": "S", "status": {"name": "Open"}, "issuetype": {"name": "Task"},
            "project": {"name": "P"}, "assignee": {"name": "jdoe", "displayName": "J Doe"}}}]}
        """
        let response = try decoder.decode(JiraResponse.self, from: Data(json.utf8))
        #expect(response.isLast == nil)
        let issue = try #require(response.issues?.first)
        #expect(issue.fields.assignee?.name == "jdoe")
        #expect(issue.fields.status.iconUrl == nil)
    }

    @Test func nullAssignee() throws {
        let json = """
        {"issues": [{"key": "A-1", "fields": {"summary": "S", "status": {"name": "Open"},
          "issuetype": {"name": "Task"}, "project": {"name": "P"}, "assignee": null}}]}
        """
        let response = try decoder.decode(JiraResponse.self, from: Data(json.utf8))
        #expect(response.issues?.first?.fields.assignee == nil)
    }

    @Test func emptyIssues() throws {
        let response = try decoder.decode(JiraResponse.self, from: Data(#"{"isLast": true, "issues": []}"#.utf8))
        #expect(response.issues?.isEmpty == true)
        #expect(response.isLast == true)
    }

    @Test func cloudSearchWithTransitions() throws {
        let json = """
        {"isLast": true, "issues": [
          {"id": "1", "key": "AB-1", "expand": "operations,transitions", "fields": {
            "summary": "S", "status": {"name": "To Do"}, "issuetype": {"name": "Bug"}, "project": {"name": "P"}},
           "transitions": [{"id": "11", "name": "Start", "to": {"name": "In Progress"}}, {"id": "21", "name": "Done"}]}]}
        """
        let response = try decoder.decode(JiraResponse.self, from: Data(json.utf8))
        let issue = try #require(response.issues?.first)
        #expect(issue.transitions?.map(\.id) == ["11", "21"])
        #expect(issue.transitions?.map(\.name) == ["Start", "Done"])
    }

    @Test func serverSearchWithTransitions() throws {
        let json = """
        {"expand": "schema,names", "startAt": 0, "maxResults": 50, "total": 1, "issues": [
          {"expand": "operations,transitions", "id": "10", "key": "SRV-1", "fields": {
            "summary": "S", "status": {"name": "Open"}, "issuetype": {"name": "Task"}, "project": {"name": "P"}},
           "transitions": [{"id": "5", "name": "Resolve Issue", "opsbarSequence": 10}]}]}
        """
        let response = try decoder.decode(JiraResponse.self, from: Data(json.utf8))
        let issue = try #require(response.issues?.first)
        #expect(issue.transitions?.map(\.id) == ["5"])
        #expect(issue.transitions?.first?.name == "Resolve Issue")
    }

    @Test func issueWithoutTransitions() throws {
        let json = """
        {"issues": [{"key": "A-1", "fields": {"summary": "S", "status": {"name": "Open"},
          "issuetype": {"name": "Task"}, "project": {"name": "P"}}}]}
        """
        let response = try decoder.decode(JiraResponse.self, from: Data(json.utf8))
        #expect(response.issues?.first?.transitions == nil)
    }

    @Test func latestRelease() throws {
        let json = #"{"name": "JiraBar 1.4", "tag_name": "v1.4", "html_url": "https://github.com/x/y/releases/v1.4", "assets": [{"name": "JiraBar.zip"}]}"#
        let release = try decoder.decode(LatestRelease.self, from: Data(json.utf8))
        #expect(release.tagName == "v1.4")
        #expect(release.htmlUrl.hasSuffix("v1.4"))
        #expect(release.assets.first?.name == "JiraBar.zip")
    }
}
