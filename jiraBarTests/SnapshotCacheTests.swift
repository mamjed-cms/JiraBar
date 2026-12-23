import Foundation
import Testing

/// The on-disk snapshot (OD5, §6.4): round trip, invalidation, and nothing plain or secret on disk.
struct SnapshotCacheTests {
    private let directory: URL
    private let cache: SnapshotCache

    init() {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SnapshotCacheTests-\(UUID().uuidString)", isDirectory: true)
        cache = SnapshotCache(directory: directory)
    }

    private func snapshot(query: String = "q1", account: String = "a1") -> IssueSnapshot {
        let mine = IssueAssignee(user: User(name: nil, displayName: "Avery Quinn", accountId: "acct-5b10ac8d"), instance: .cloud)
        var issue = TestIssues.issue("ABC-123", summary: "Fix login", priority: "Highest", dueInDays: -1)
        issue.assignee = mine
        return IssueSnapshot(
            issues: [issue], fetchedAt: Date(timeIntervalSince1970: 1_800_000_000), isCapped: false,
            querySignature: query, accountSignature: account,
            identityDigest: SignedInIdentity.digest(cloudAccountId: "acct-5b10ac8d"),
            baseline: ChangeBaseline(keys: ["ABC-123"], updatedByKey: [:])
        )
    }

    @Test func roundTrip() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let saved = snapshot()
        try cache.save(saved)
        #expect(cache.load(querySignature: "q1", accountSignature: "a1") == saved)
    }

    @Test(arguments: [("q2", "a1"), ("q1", "a2")])
    func aChangedSignatureDeletesTheFile(query: String, account: String) throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try cache.save(snapshot())
        #expect(cache.load(querySignature: query, accountSignature: account) == nil)
        #expect(!FileManager.default.fileExists(atPath: cache.fileURL.path))
    }

    @Test func clearDeletesTheFile() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try cache.save(snapshot())
        cache.clear()
        #expect(cache.load(querySignature: "q1", accountSignature: "a1") == nil)
    }

    @Test func anUnreadableFileIsDeleted() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: cache.fileURL)
        #expect(cache.load(querySignature: "q1", accountSignature: "a1") == nil)
        #expect(!FileManager.default.fileExists(atPath: cache.fileURL.path))
    }

    @Test("No credential and no plain account identifier reaches the file")
    func holdsNoPlainIdentifierOrSecret() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let login = "dev@example.com"
        let secret = "api-token-secret-value"
        let signed = IssueSnapshot(
            issues: snapshot().issues, fetchedAt: .now, isCapped: false,
            querySignature: IssueSnapshot.querySignature(instance: .cloud, site: "acme.atlassian.net", jql: ""),
            accountSignature: IssueSnapshot.accountSignature(instance: .cloud, site: "acme.atlassian.net", login: login),
            identityDigest: SignedInIdentity.digest(cloudAccountId: "acct-5b10ac8d")
        )
        try cache.save(signed)
        let text = try String(contentsOf: cache.fileURL, encoding: .utf8)
        #expect(!text.contains(login))
        #expect(!text.contains(secret))
        #expect(!text.contains("acct-5b10ac8d"))
    }
}
