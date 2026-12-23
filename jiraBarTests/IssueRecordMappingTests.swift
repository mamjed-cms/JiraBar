import Foundation
import Testing

/// The ranking fields come from the one search (§6.1) and map into `IssueRecord` with digests only.
struct IssueRecordMappingTests {
    private let decoder = JSONDecoder()

    private func issue(_ json: String) throws -> Issue {
        let response = try decoder.decode(JiraResponse.self, from: Data(#"{"issues": [\#(json)]}"#.utf8))
        return try #require(response.issues?.first)
    }

    @Test func cloudIssueWithEveryRankingField() throws {
        let issue = try issue("""
        {"key": "ABC-123", "fields": {
          "summary": "Fix login", "status": {"name": "In Progress", "statusCategory": {"key": "indeterminate"}},
          "issuetype": {"name": "Bug"}, "project": {"name": "Web"},
          "assignee": {"displayName": "Avery Quinn", "accountId": "5b10ac8d82e05b22cc7d4ef5"},
          "priority": {"name": "Highest"}, "duedate": "2026-12-21", "updated": "2026-12-22T06:30:00.000-0500"},
         "transitions": [{"id": "31", "name": "Resolve", "to": {"name": "Done", "statusCategory": {"key": "done"}}},
                         {"id": "41", "name": "Park"}]}
        """)
        let record = IssueRecord(issue: issue, instance: .cloud)
        #expect(record.stage == .inProgress)
        #expect(record.priorityName == "Highest")
        #expect(record.due == JiraDay(year: 2026, month: 12, day: 21))
        #expect(record.updated == Date(timeIntervalSince1970: 1_797_939_000))
        #expect(record.assignee?.displayName == "Avery Quinn")
        #expect(record.assignee?.identityDigest == SignedInIdentity.digest(cloudAccountId: "5b10ac8d82e05b22cc7d4ef5"))
        #expect(record.transitions == [
            TransitionOption(id: "31", name: "Resolve", targetStatus: "Done"),
            TransitionOption(id: "41", name: "Park", targetStatus: nil),
        ])
    }

    @Test("Server matches the username case-insensitively, and the plain name is never kept")
    func serverAssigneeDigest() throws {
        let issue = try issue("""
        {"key": "SRV-7", "fields": {"summary": "S", "status": {"name": "Open", "statusCategory": {"key": "new"}},
          "issuetype": {"name": "Task"}, "project": {"name": "P"}, "assignee": {"name": "AQuinn", "displayName": "Avery"}}}
        """)
        let record = IssueRecord(issue: issue, instance: .server)
        #expect(record.stage == .toDo)
        #expect(SignedInIdentity.server(username: "aquinn").matches(assignee: record.assignee))
        let encoded = try String(decoding: JSONEncoder().encode(record), as: UTF8.self)
        #expect(!encoded.contains("AQuinn"))
        #expect(!encoded.lowercased().contains("aquinn"))
    }

    @Test("Older instances and fixtures without the new fields still decode")
    func missingFieldsDecodeAsNil() throws {
        let issue = try issue("""
        {"key": "A-1", "fields": {"summary": "S", "status": {"name": "Open"}, "issuetype": {"name": "Task"},
          "project": {"name": "P"}, "assignee": null, "priority": null, "duedate": null}}
        """)
        let record = IssueRecord(issue: issue, instance: .cloud)
        #expect(record.stage == .unknown)
        #expect(record.priorityName == nil)
        #expect(record.due == nil)
        #expect(record.updated == nil)
        #expect(record.assignee == nil)
        #expect(record.transitions.isEmpty)
    }

    @Test func cloudAssigneeWithoutAccountIdHasNoDigest() throws {
        let issue = try issue("""
        {"key": "A-2", "fields": {"summary": "S", "status": {"name": "Done", "statusCategory": {"key": "done"}},
          "issuetype": {"name": "Task"}, "project": {"name": "P"}, "assignee": {"displayName": "Someone"}}}
        """)
        let record = IssueRecord(issue: issue, instance: .cloud)
        #expect(record.stage == .done)
        #expect(record.assignee?.identityDigest == nil)
    }

    @Test(arguments: [
        (JiraInstanceType.cloud, #"{"accountId": "abc"}"#, SignedInIdentity?.some(.cloud(accountId: "abc"))),
        (.cloud, #"{"name": "aquinn"}"#, nil),
        (.server, #"{"name": "aquinn"}"#, .server(username: "aquinn")),
        (.server, #"{"name": "anonymous"}"#, nil),
        (.server, #"{}"#, nil),
    ])
    func myselfNamesTheSignedInUser(instance: JiraInstanceType, json: String, identity: SignedInIdentity?) throws {
        let myself = try decoder.decode(JiraMyself.self, from: Data(json.utf8))
        #expect(SignedInIdentity.reading(myself: myself, instance: instance) == identity)
    }
}
