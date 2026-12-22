import Foundation

/// The last good search result, as rendered and as cached on disk (§6.2, OD5).
///
/// It holds no credential and no plain account identifier: assignees carry digests only, and the
/// query and account signatures are SHA-256 digests (A9).
struct IssueSnapshot: Codable, Hashable, Sendable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var issues: [IssueRecord]
    /// Last successful fetch, local clock (R1).
    var fetchedAt: Date
    var isCapped: Bool
    /// Server/Data Center only: the total number of matching issues.
    var totalMatching: Int?
    var querySignature: String
    var accountSignature: String
    var identityDigest: String?
    /// The marker baseline from when the window last closed.
    var baseline: ChangeBaseline?

    init(
        issues: [IssueRecord],
        fetchedAt: Date,
        isCapped: Bool,
        totalMatching: Int? = nil,
        querySignature: String,
        accountSignature: String,
        identityDigest: String? = nil,
        baseline: ChangeBaseline? = nil
    ) {
        self.schemaVersion = Self.currentSchemaVersion
        self.issues = issues
        self.fetchedAt = fetchedAt
        self.isCapped = isCapped
        self.totalMatching = totalMatching
        self.querySignature = querySignature
        self.accountSignature = accountSignature
        self.identityDigest = identityDigest
        self.baseline = baseline
    }

    /// Instance type, site and the effective JQL, hashed: an empty stored query and the default query
    /// it stands for (OD-Q7) share one signature.
    static func querySignature(instance: JiraInstanceType, site: String, jql: String) -> String {
        let query = DefaultQuery.effective(jql)
        return SignedInIdentity.sha256Hex("query\u{1F}\(instance.rawValue)\u{1F}\(site.lowercased())\u{1F}\(query)")
    }

    /// Instance type, site and the configured email or username, hashed; never the secret.
    static func accountSignature(instance: JiraInstanceType, site: String, login: String) -> String {
        SignedInIdentity.sha256Hex("account\u{1F}\(instance.rawValue)\u{1F}\(site.lowercased())\u{1F}\(login.lowercased())")
    }

    /// A snapshot is usable only for the same schema, query and account (§6.4).
    func isValid(querySignature: String, accountSignature: String) -> Bool {
        schemaVersion == Self.currentSchemaVersion
            && self.querySignature == querySignature
            && self.accountSignature == accountSignature
    }
}
