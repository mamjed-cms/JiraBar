import Foundation

/// Everything the status block judges (§3.1, §6 `ConnectionStatus`).
struct ConnectionInputs: Hashable, Sendable {
    var instance: JiraInstanceType
    var authKind: JiraAuthKind
    var configuration: ConfigurationStatus
    /// `false` when a site is present but `JiraEndpoints` can't build a URL from it.
    var siteIsValid: Bool
    var gate: ConnectionGate
    var isChecking = false
    var lastCheck: CheckResult?
    var lastQueryCheck: QueryCheckResult?
    var sync = SyncRecord()
    /// `DefaultQuery.effective(jql)` of the stored query.
    var effectiveQuery: String
    var now: Date
    var refreshMinutes: Int
}

/// The first §3.1 state that holds, by precedence.
enum ConnectionState: Hashable, Sendable {
    /// 1
    case checking
    /// 2a
    case signInRejected(SignInRejection)
    /// 2b, with every message Jira sent.
    case queryRejected([String])
    /// 2c
    case siteInvalid
    /// 2d
    case accountNotConfirmed(serverTokenWithoutUsername: Bool)
    /// 3
    case notSetUp([MissingPart])
    /// 4
    case notCheckedYet
    /// 6
    case failedPastBudget(CheckFailure)
    /// 7
    case stale
    /// 8
    case failedWithinBudget(CheckFailure)
    /// 9
    case connected
    /// Trusted settings whose first refresh or check has not finished (spec gap).
    case loading

    /// 2a to 2d: the red symbol states (§2.7).
    var needsAction: Bool {
        switch self {
        case .signInRejected, .queryRejected, .siteInvalid, .accountNotConfirmed: true
        default: false
        }
    }

    /// The transient cause in states 6 and 8.
    var transientFailure: CheckFailure? {
        switch self {
        case .failedPastBudget(let failure), .failedWithinBudget(let failure): failure
        default: nil
        }
    }
}

/// Pure judgment of the status block (§3.1).
enum ConnectionStatus {
    static func evaluate(_ inputs: ConnectionInputs) -> ConnectionState {
        let key = inputs.gate.currentKey
        let latest = latestAttempt(inputs, key: key)

        if inputs.isChecking { return .checking }
        if case .failed(.signInRejected(let rejection))? = latest { return .signInRejected(rejection) }
        if let messages = queryRejection(inputs, key: key) { return .queryRejected(messages) }
        if case .missing(let missing) = inputs.configuration, !missing.contains(.site), !inputs.siteIsValid {
            return .siteInvalid
        }
        if case .ready = inputs.configuration, !inputs.siteIsValid { return .siteInvalid }
        if case .connected(.notConfirmed(let serverToken))? = latest {
            return .accountNotConfirmed(serverTokenWithoutUsername: serverToken)
        }
        if case .missing(let missing) = inputs.configuration { return .notSetUp(missing) }
        if !inputs.gate.isChecked && !inputs.gate.hasBeenTried { return .notCheckedYet }

        let freshness = inputs.sync.lastSuccessAt.map {
            FreshnessPolicy.evaluate(fetchedAt: $0, now: inputs.now, refreshMinutes: inputs.refreshMinutes)
        }
        if case .failed(let failure)? = latest, failure.isTransient {
            if freshness == nil || freshness?.isStale == true { return .failedPastBudget(failure) }
        }
        if freshness?.isStale == true { return .stale }
        if case .failed(let failure)? = latest, failure.isTransient { return .failedWithinBudget(failure) }
        if case .connected? = latest { return .connected }
        if inputs.sync.lastSuccessKey == key { return .connected }
        return .loading
    }

    enum Attempt: Hashable, Sendable {
        case connected(IdentityConfirmation)
        case failed(CheckFailure)
    }

    /// The newer of the latest check and the latest refresh made with the current key.
    static func latestAttempt(_ inputs: ConnectionInputs, key: ConfigurationKey) -> Attempt? {
        var candidates: [(Date, Attempt)] = []
        if let check = inputs.lastCheck, check.key == key {
            switch check.outcome {
            case .connected(let identity): candidates.append((check.at, .connected(identity)))
            case .failed(let failure): candidates.append((check.at, .failed(failure)))
            }
        }
        let sync = inputs.sync
        if sync.lastAttemptKey == key, let at = sync.lastAttemptAt {
            if let failure = sync.lastFailure {
                candidates.append((at, .failed(failure)))
            } else if sync.lastSuccessKey == key, let success = sync.lastSuccessAt {
                // A refresh says nothing new about the account; keep a check's identity finding.
                let identity: IdentityConfirmation
                if let check = inputs.lastCheck, check.key == key, case .connected(let found) = check.outcome {
                    identity = found
                } else {
                    identity = .confirmed
                }
                candidates.append((success, .connected(identity)))
            }
        }
        return candidates.max { $0.0 < $1.0 }?.1
    }

    /// Jira's messages when the newest result for the current key and the stored query was a 400.
    static func queryRejection(_ inputs: ConnectionInputs, key: ConfigurationKey) -> [String]? {
        var results: [(Date, [String]?)] = []
        if let check = inputs.lastCheck, check.key == key, check.query == inputs.effectiveQuery {
            if case .queryRejected(let messages)? = check.failure { results.append((check.at, messages)) }
            else if check.failure == nil { results.append((check.at, nil)) }
        }
        if let check = inputs.lastQueryCheck, check.key == key, check.query == inputs.effectiveQuery {
            if case .queryRejected(let messages)? = check.failure { results.append((check.at, messages)) }
            else if check.failure == nil { results.append((check.at, nil)) }
        }
        let sync = inputs.sync
        if sync.lastAttemptKey == key, sync.lastAttemptQuery == inputs.effectiveQuery, let at = sync.lastAttemptAt {
            if case .queryRejected(let messages)? = sync.lastFailure { results.append((at, messages)) }
            else if sync.lastFailure == nil, sync.syncedQuery == inputs.effectiveQuery { results.append((at, nil)) }
        }
        guard let newest = results.max(by: { $0.0 < $1.0 }) else { return nil }
        return newest.1
    }
}
