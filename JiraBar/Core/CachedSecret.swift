import Foundation

/// In-memory cache in front of a secret store (the Keychain in the app). Pure and Foundation-only
/// so the failure handling can be unit tested with fake read/write closures.
///
/// - A failed read returns "" and is NOT cached, so the next read retries.
/// - A failed write keeps the previously cached value.
/// Neither path crashes; errors are reported through `onError`, which must never log secret values.
final class CachedSecret {
    private var cached: String?
    private let read: () throws -> String?
    private let write: (String) throws -> Void

    init(read: @escaping () throws -> String?, write: @escaping (String) throws -> Void) {
        self.read = read
        self.write = write
    }

    func value(onError: (Error) -> Void = { _ in }) -> String {
        if let cached { return cached }
        do {
            let loaded = try read() ?? ""
            cached = loaded
            return loaded
        } catch {
            onError(error)
            return ""
        }
    }

    /// Returns `true` when the new value was stored.
    @discardableResult
    func set(_ newValue: String, onError: (Error) -> Void = { _ in }) -> Bool {
        do {
            try write(newValue)
            cached = newValue
            return true
        } catch {
            onError(error)
            return false
        }
    }
}
