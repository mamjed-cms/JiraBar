import Foundation

/// Status bar title for a search result: the number of issues returned, with a trailing "+"
/// when more issues match than were returned (Cloud: `isLast == false` or a `nextPageToken`;
/// Server: `total` greater than the number of returned issues).
enum IssueCountTitle {
    static func title(for response: JiraResponse) -> String {
        let count = response.issues?.count ?? 0
        return isCapped(response, returned: count) ? "\(count)+" : "\(count)"
    }

    static func isCapped(_ response: JiraResponse, returned: Int) -> Bool {
        if response.isLast == false { return true }
        if let token = response.nextPageToken, !token.isEmpty { return true }
        if let total = response.total, total > returned { return true }
        return false
    }
}
