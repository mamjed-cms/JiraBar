import Foundation

/// The stored query texts from before each replacement in this Settings window (§2.6, `ACT-19`): a
/// stack. View state for the window's lifetime only; never stored.
struct ReplacementHistory: Hashable, Sendable {
    struct Entry: Hashable, Sendable {
        /// The stored `jql` text exactly as it was (`""` for the defaults).
        let text: String
        /// The preset's or saved filter's name when the replaced state was one; `nil` otherwise.
        let name: String?
    }

    private(set) var entries: [Entry] = []

    var isEmpty: Bool { entries.isEmpty }

    /// The entry "Put back query" restores, which the "Replaced …" line names.
    var top: Entry? { entries.last }

    mutating func push(_ entry: Entry) {
        entries.append(entry)
    }

    @discardableResult
    mutating func pop() -> Entry? {
        entries.popLast()
    }
}
