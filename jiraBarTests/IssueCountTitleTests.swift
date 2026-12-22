import Foundation
import Testing

@Suite struct IssueCountTitleTests {
    private func response(_ json: String) throws -> JiraResponse {
        try JSONDecoder().decode(JiraResponse.self, from: Data(json.utf8))
    }

    private static let issue = #"{"key": "A-1", "fields": {"summary": "S", "status": {"name": "Open"}, "issuetype": {"name": "Task"}, "project": {"name": "P"}}}"#

    @Test func cloudLastPage() throws {
        #expect(IssueCountTitle.title(for: try response(#"{"isLast": true, "issues": [\#(Self.issue)]}"#)) == "1")
    }

    @Test func cloudNotLast() throws {
        #expect(IssueCountTitle.title(for: try response(#"{"isLast": false, "nextPageToken": "t", "issues": [\#(Self.issue)]}"#)) == "1+")
    }

    @Test func cloudNextPageTokenOnly() throws {
        #expect(IssueCountTitle.title(for: try response(#"{"nextPageToken": "t", "issues": [\#(Self.issue)]}"#)) == "1+")
    }

    @Test func serverTotalGreater() throws {
        #expect(IssueCountTitle.title(for: try response(#"{"total": 120, "issues": [\#(Self.issue)]}"#)) == "1+")
    }

    @Test func serverTotalEqual() throws {
        #expect(IssueCountTitle.title(for: try response(#"{"total": 1, "issues": [\#(Self.issue)]}"#)) == "1")
    }

    @Test func emptyAndMissing() throws {
        #expect(IssueCountTitle.title(for: try response(#"{"isLast": true, "issues": []}"#)) == "0")
        #expect(IssueCountTitle.title(for: JiraResponse()) == "0")
    }
}
