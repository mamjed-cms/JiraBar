import CryptoKit
import Foundation

/// The account JiraBar is signed in as, used only to decide "assigned to you" (OD2, §2.5).
///
/// Only `digest` is ever stored (A9): the SHA-256 of the Cloud `accountId`, or of the lowercased
/// Server username. Matching hashes the assignee the same way.
enum SignedInIdentity: Hashable, Sendable {
    case cloud(accountId: String)
    case server(username: String)

    var digest: String {
        switch self {
        case .cloud(let accountId): Self.digest(cloudAccountId: accountId)
        case .server(let username): Self.digest(serverUsername: username)
        }
    }

    func matches(assignee: IssueAssignee?) -> Bool {
        assignee?.identityDigest == digest
    }

    static func digest(cloudAccountId: String) -> String {
        sha256Hex(cloudAccountId)
    }

    /// Server names compare case-insensitively (§2.5), so the digest is of the lowercased name.
    static func digest(serverUsername: String) -> String {
        sha256Hex(serverUsername.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
    }

    /// Reads the `X-AUSERNAME` header of a Server search response (P19).
    static func reading(serverUsernameHeader value: String?) -> ServerHeaderReading {
        guard let name = value?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else {
            return .absent
        }
        // Jira answers an unauthenticated request as `anonymous`: a rejected sign-in (P11, P19).
        if name.lowercased() == "anonymous" { return .anonymous }
        return .identity(.server(username: name))
    }

    static func sha256Hex(_ value: String) -> String {
        let hexDigits = Array("0123456789abcdef")
        var result = ""
        result.reserveCapacity(64)
        for byte in SHA256.hash(data: Data(value.utf8)) {
            result.append(hexDigits[Int(byte >> 4)])
            result.append(hexDigits[Int(byte & 0x0F)])
        }
        return result
    }
}

/// What the `X-AUSERNAME` header of a Server search says about the signed-in user.
enum ServerHeaderReading: Hashable, Sendable {
    case identity(SignedInIdentity)
    /// The search ran as nobody: classified as a rejected sign-in.
    case anonymous
    case absent
}
