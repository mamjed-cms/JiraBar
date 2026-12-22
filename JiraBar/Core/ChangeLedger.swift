import Foundation

/// A passive marker shown in the window only (OD4).
enum ChangeMarker: String, Codable, Hashable, Sendable {
    case new
    case changed
}

/// The keys and `updated` values at the moment the window last closed (§2.7.6, A9).
struct ChangeBaseline: Codable, Hashable, Sendable {
    var keys: Set<String>
    var updatedByKey: [String: Date]

    init(keys: Set<String> = [], updatedByKey: [String: Date] = [:]) {
        self.keys = keys
        self.updatedByKey = updatedByKey
    }

    init(issues: [IssueRecord]) {
        keys = Set(issues.map(\.key))
        updatedByKey = Dictionary(issues.compactMap { issue in issue.updated.map { (issue.key, $0) } }) { first, _ in first }
    }
}

/// "New" and "Changed" markers (OD4, §2.7.6). Markers never notify, never change the status item
/// and never make an issue need you.
enum ChangeLedger {
    /// Markers for the current issues against the baseline, after re-baselining self-touched keys
    /// (F10). On first run (no baseline) nothing is marked.
    static func markers(
        current: [IssueRecord],
        baseline: ChangeBaseline?,
        selfTouched: Set<String>
    ) -> [String: ChangeMarker] {
        guard let baseline else { return [:] }
        let effective = rebaseline(baseline, selfTouched: selfTouched, latest: current)
        var result: [String: ChangeMarker] = [:]
        for issue in current {
            if !effective.keys.contains(issue.key) {
                result[issue.key] = .new
            } else if let updated = issue.updated,
                      let seen = effective.updatedByKey[issue.key],
                      updated > seen {
                result[issue.key] = .changed
            }
        }
        return result
    }

    /// Replaces the baseline value of every key opened in Jira or moved from JiraBar with its latest
    /// fetched `updated`, so the developer's own edits do not mark it "Changed" (F10).
    static func rebaseline(
        _ baseline: ChangeBaseline,
        selfTouched: Set<String>,
        latest: [IssueRecord]
    ) -> ChangeBaseline {
        var result = baseline
        for issue in latest where selfTouched.contains(issue.key) {
            result.keys.insert(issue.key)
            if let updated = issue.updated {
                result.updatedByKey[issue.key] = updated
            }
        }
        return result
    }
}
