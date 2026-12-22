import Foundation
import Testing

struct IssueSnapshotTests {
    private let accountId = "557058:3f9a0c1e-avery"
    private let email = "avery.quinn@acme.example"

    private func snapshot() -> IssueSnapshot {
        let digest = SignedInIdentity.digest(cloudAccountId: accountId)
        let me = IssueAssignee(displayName: "Avery Quinn", identityDigest: digest)
        let issue = IssueRecord(
            key: "ABC-123", summary: "Fix login redirect loop", statusName: "In Progress", stage: .inProgress,
            typeName: "Bug", projectName: "Accounts", assignee: me, priorityName: "Highest",
            due: JiraDay(year: 2026, month: 12, day: 21), updated: Date(timeIntervalSince1970: 1_797_920_000),
            transitions: [TransitionOption(id: "31", name: "Done", targetStatus: "Done")]
        )
        return IssueSnapshot(
            issues: [issue],
            fetchedAt: Date(timeIntervalSince1970: 1_797_931_000),
            isCapped: true,
            totalMatching: 23,
            querySignature: IssueSnapshot.querySignature(instance: .cloud, site: "acme.atlassian.net", jql: "assignee = currentUser()"),
            accountSignature: IssueSnapshot.accountSignature(instance: .cloud, site: "acme.atlassian.net", login: email),
            identityDigest: digest,
            baseline: ChangeBaseline(issues: [issue])
        )
    }

    @Test func codableRoundTrip() throws {
        let original = snapshot()
        let decoded = try JSONDecoder().decode(IssueSnapshot.self, from: JSONEncoder().encode(original))
        #expect(decoded == original)
    }

    @Test func encodedJSONHoldsNoPlainIdentifier() throws {
        let json = String(decoding: try JSONEncoder().encode(snapshot()), as: UTF8.self)
        #expect(json.contains(accountId) == false)
        #expect(json.contains(email) == false)
        #expect(json.contains("avery.quinn") == false)
        #expect(json.contains("currentUser") == false)
    }

    @Test func changedSignatureInvalidates() {
        let cached = snapshot()
        let sameQuery = IssueSnapshot.querySignature(instance: .cloud, site: "acme.atlassian.net", jql: "assignee = currentUser()")
        let sameAccount = IssueSnapshot.accountSignature(instance: .cloud, site: "ACME.atlassian.net", login: email.uppercased())
        let otherQuery = IssueSnapshot.querySignature(instance: .cloud, site: "acme.atlassian.net", jql: "project = OPS")
        let otherAccount = IssueSnapshot.accountSignature(instance: .server, site: "acme.atlassian.net", login: email)

        #expect(cached.isValid(querySignature: sameQuery, accountSignature: sameAccount))
        #expect(cached.isValid(querySignature: otherQuery, accountSignature: sameAccount) == false)
        #expect(cached.isValid(querySignature: sameQuery, accountSignature: otherAccount) == false)
    }

    @Test func olderSchemaInvalidates() {
        var cached = snapshot()
        cached.schemaVersion = 0
        #expect(cached.isValid(querySignature: cached.querySignature, accountSignature: cached.accountSignature) == false)
    }

    @Test(arguments: [
        ("https://jira.example.com", true),
        ("https://jira.example.com/", true),
        ("HTTPS://JIRA.EXAMPLE.COM", true),
        ("", true),
        ("https://jira.acme.example", false),
    ])
    func serverPlaceholderHostCountsAsMissing(host: String, missing: Bool) {
        let status = ConfigurationStatus.evaluate(instance: .server, orgName: "", jiraHost: host, hasCredential: true)
        #expect((status == .missing([.site])) == missing)
    }

    @Test func missingPartsAreListedInOrder() {
        let status = ConfigurationStatus.evaluate(instance: .cloud, orgName: " ", jiraHost: "", hasCredential: false)
        #expect(status == .missing([.site, .credential]))
        #expect(ConfigurationStatus.evaluate(instance: .cloud, orgName: "acme", jiraHost: "", hasCredential: true) == .ready)
    }

    @Test func emptyQueryIsTheDefaultQueryAndShareItsSignature() {
        let empty = IssueSnapshot.querySignature(instance: .cloud, site: "acme.atlassian.net", jql: "  ")
        let defaultQuery = IssueSnapshot.querySignature(instance: .cloud, site: "acme.atlassian.net", jql: DefaultQuery.myOpenIssues)
        #expect(empty == defaultQuery)
    }
}
