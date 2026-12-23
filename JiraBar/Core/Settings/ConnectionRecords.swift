import Foundation

/// What the latest refreshes found, in memory (settings DESIGN §2.6 "A sync finishes", `HON-01`). The
/// live refresh in `AppDelegate` writes it; Settings reads it. `syncedQuery` is the effective query
/// text of the search that produced the current issues (`nil` until a refresh has succeeded since
/// launch, or for a snapshot restored from the cache).
struct SyncRecord: Hashable, Sendable {
    var lastSuccessAt: Date?
    var lastSuccessKey: ConfigurationKey?
    var issueCount: Int?
    /// More issues match than were returned (P3).
    var isCapped = false
    /// The `maxResults` the last successful refresh asked for.
    var limit: Int?
    var syncedQuery: String?
    /// The latest completed attempt.
    var lastAttemptAt: Date?
    var lastAttemptKey: ConfigurationKey?
    /// The query the latest completed attempt ran.
    var lastAttemptQuery: String?
    /// `nil` when the latest attempt succeeded, or none has run.
    var lastFailure: CheckFailure?
    var isRefreshing = false

    /// A refresh started. The latest completed attempt's fields stay until it finishes.
    mutating func recordStart() {
        isRefreshing = true
    }

    mutating func recordSuccess(key: ConfigurationKey, query: String, at date: Date, count: Int, isCapped: Bool, limit: Int?) {
        isRefreshing = false
        lastAttemptKey = key
        lastAttemptQuery = query
        lastAttemptAt = date
        lastFailure = nil
        lastSuccessAt = date
        lastSuccessKey = key
        issueCount = count
        self.isCapped = isCapped
        self.limit = limit
        syncedQuery = query
    }

    mutating func recordFailure(_ failure: CheckFailure, key: ConfigurationKey, query: String, at date: Date) {
        isRefreshing = false
        lastAttemptKey = key
        lastAttemptQuery = query
        lastAttemptAt = date
        lastFailure = failure
    }
}

/// Whether Jira said who is signed in (`menu-bar-popover` §2.5).
enum IdentityConfirmation: Hashable, Sendable {
    case confirmed
    /// `serverTokenWithoutUsername`: a Server personal access token, no `X-AUSERNAME` and no username.
    case notConfirmed(serverTokenWithoutUsername: Bool)
}

/// The result of one "Check connection" (A13): the credential probe, then one search with the query.
struct CheckResult: Hashable, Sendable {
    enum Outcome: Hashable, Sendable {
        case connected(IdentityConfirmation)
        case failed(CheckFailure)
    }

    let key: ConfigurationKey
    /// The effective query the check searched with.
    let query: String
    let at: Date
    let outcome: Outcome

    var failure: CheckFailure? {
        if case .failed(let failure) = outcome { return failure }
        return nil
    }
}

/// The result of one save check (§2.6, A36): a search with the saved query and `maxResults=1`.
struct QueryCheckResult: Hashable, Sendable {
    let key: ConfigurationKey
    let query: String
    let at: Date
    /// `nil` when Jira accepted the query.
    let failure: CheckFailure?
}
