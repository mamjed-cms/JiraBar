import Foundation

/// What the find text selects (§2.7.7 rules a to d).
enum FindSelection: Hashable, Sendable {
    case issue(key: String)
    /// The "Open {KEY} in Jira" row.
    case unlistedKey(String)
    case none
}

/// The filtered list for a find text.
struct FindResult: Hashable, Sendable {
    /// Matching listed keys, in list order.
    var matches: [String]
    /// The key-shaped text, uppercased, when it equals no listed key.
    var unlistedKey: String?
    /// The "Open {KEY} in Jira" row goes first when its project key is in the snapshot, else last.
    var unlistedKeyFirst: Bool
    /// The listed key equal to the text, if any (rule a).
    var exactKey: String?

    var isEmpty: Bool { matches.isEmpty && unlistedKey == nil }
}

/// Find by key or title (§2.7.7, A8). Case- and diacritic-insensitive; filters the cached list only.
enum FindMatcher {
    /// The uppercased key when the text is key-shaped (`letters-digits`), for example "abc-140" or "utf-8".
    static func keyCandidate(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2,
              let first = parts[0].first, first.isASCII, first.isLetter,
              parts[0].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }),
              !parts[1].isEmpty, parts[1].allSatisfy({ $0.isASCII && $0.isNumber })
        else { return nil }
        return trimmed.uppercased()
    }

    /// Key prefix, or every word of the text in the summary.
    static func matches(_ issue: IssueRecord, text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        if issue.key.lowercased().hasPrefix(trimmed.lowercased()) { return true }
        let words = trimmed.split(whereSeparator: \.isWhitespace)
        return words.allSatisfy { issue.summary.localizedStandardContains($0) }
    }

    /// Filters `rows` (already in list order) and decides whether to offer the unlisted-key row.
    static func result(text: String, rows: [IssueRecord], projectKeys: Set<String>) -> FindResult {
        let matches = rows.filter { matches($0, text: text) }.map(\.key)
        let candidate = keyCandidate(text)
        let exact = candidate.flatMap { key in rows.first { $0.key.uppercased() == key }?.key }
        var unlisted: String?
        var first = false
        if let candidate, exact == nil {
            unlisted = candidate
            let project = String(candidate.split(separator: "-").first ?? "")
            first = projectKeys.contains(project)
        }
        return FindResult(matches: matches, unlistedKey: unlisted, unlistedKeyFirst: first, exactKey: exact)
    }

    /// The selection on every text change (F18): (a) the listed issue whose key equals the text; else
    /// (b) the unlisted-key row when its project is in the snapshot; else (c) the first visible match;
    /// else (d) the unlisted-key row for a project not in the snapshot; else none.
    static func selection(for result: FindResult) -> FindSelection {
        if let exact = result.exactKey { return .issue(key: exact) }
        if let key = result.unlistedKey, result.unlistedKeyFirst { return .unlistedKey(key) }
        if let first = result.matches.first { return .issue(key: first) }
        if let key = result.unlistedKey { return .unlistedKey(key) }
        return .none
    }

    /// A refresh while find text is present keeps a still-visible selection, else applies (c) then (d).
    static func selectionAfterRefresh(previous: FindSelection, result: FindResult) -> FindSelection {
        switch previous {
        case .issue(let key) where result.matches.contains(key):
            return previous
        case .unlistedKey(let key) where result.unlistedKey == key:
            return previous
        default:
            if let first = result.matches.first { return .issue(key: first) }
            if let key = result.unlistedKey { return .unlistedKey(key) }
            return .none
        }
    }

    /// When the find text is cleared: the selection from before typing if still listed, else the default.
    static func restoreOnClear(beforeFind: String?, listedKeys: [String], defaultSelection: String?) -> String? {
        if let beforeFind, listedKeys.contains(beforeFind) { return beforeFind }
        return defaultSelection
    }
}
