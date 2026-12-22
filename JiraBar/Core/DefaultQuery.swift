import Foundation

/// The query JiraBar runs when the stored JQL is empty (owner decision OD-Q7, 2026-12-22).
/// An empty query used to return every issue the account can see; it now means "my open issues".
enum DefaultQuery {
    static let myOpenIssues = "assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC"

    /// The JQL to send: the stored query, or `myOpenIssues` when it is empty or whitespace.
    static func effective(_ stored: String) -> String {
        stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? myOpenIssues : stored
    }
}
