import Foundation

/// The last good snapshot on disk, owner-approved (OD5, §6.4): a JSON file in the app's sandbox
/// container (Application Support), written atomically.
///
/// It holds no credential and no plain email, username or `accountId`: issues keep assignee digests
/// only, and the query and account signatures and the identity are SHA-256 digests (A9). It is
/// deleted when the query or account signature no longer matches, when a response reports a
/// different signed-in identity, and on sign-out.
struct SnapshotCache: Sendable {
    static let fileName = "snapshot.json"

    let fileURL: URL

    init(directory: URL) {
        fileURL = directory.appendingPathComponent(Self.fileName, isDirectory: false)
    }

    /// `~/Library/Containers/<bundle id>/Data/Library/Application Support/JiraBar/` in the sandbox.
    static func standard(fileManager: FileManager = .default) -> SnapshotCache? {
        guard let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        return SnapshotCache(directory: support.appendingPathComponent("JiraBar", isDirectory: true))
    }

    /// The cached snapshot when it belongs to this query and account; otherwise the file is deleted
    /// and `nil` is returned. A file that does not decode (an older schema) is deleted too.
    func load(querySignature: String, accountSignature: String) -> IssueSnapshot? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        guard let snapshot = try? Self.decoder.decode(IssueSnapshot.self, from: data),
              snapshot.isValid(querySignature: querySignature, accountSignature: accountSignature)
        else {
            clear()
            return nil
        }
        return snapshot
    }

    func save(_ snapshot: IssueSnapshot) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try Self.encoder.encode(snapshot).write(to: fileURL, options: [.atomic])
    }

    func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return decoder
    }()
}
