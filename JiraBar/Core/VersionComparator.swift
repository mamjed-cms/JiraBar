import Foundation

/// Compares the running app version with a GitHub release tag. Pure and Foundation-only.
enum VersionComparator {
    /// `true` only when `latestTag` is strictly newer than `current`.
    /// Only a single leading `v`/`V` is stripped. Components compare numerically and missing
    /// components count as 0 (`1.2` == `1.2.0`). Anything malformed (including pre-release
    /// suffixes such as `-beta`) is never reported as newer.
    static func isNewer(latestTag: String, than current: String) -> Bool {
        guard let latest = components(latestTag), let installed = components(current) else { return false }
        let count = max(latest.count, installed.count)
        for index in 0..<count {
            let lhs = index < latest.count ? latest[index] : 0
            let rhs = index < installed.count ? installed[index] : 0
            if lhs != rhs { return lhs > rhs }
        }
        return false
    }

    static func components(_ version: String) -> [Int]? {
        var text = Substring(version)
        if let first = text.first, first == "v" || first == "V" { text = text.dropFirst() }
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard !parts.isEmpty else { return nil }
        var numbers: [Int] = []
        for part in parts {
            guard !part.isEmpty,
                  part.unicodeScalars.allSatisfy({ (0x30...0x39).contains($0.value) }),
                  let number = Int(part)
            else { return nil }
            numbers.append(number)
        }
        return numbers
    }
}
