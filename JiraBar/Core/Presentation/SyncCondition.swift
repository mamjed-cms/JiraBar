import Foundation

/// The one sync condition the rail and the status item show, by the §3 precedence (F6).
enum SyncCondition: Hashable, Sendable {
    // (1) Action needed, in this order.
    case signInRejected(SignInRejection)
    case queryRejected(message: String?)
    case invalidSite
    case accountNotConfirmed(NotConfirmedReason)
    // (2)
    case unconfigured([MissingPart])
    // (3) to (6), with a snapshot.
    case failedPastBudget(SyncFailure, fetchedAt: Date)
    case stale(fetchedAt: Date)
    case failedWithinBudget(SyncFailure, fetchedAt: Date)
    case fresh(fetchedAt: Date)
    // No snapshot yet.
    case loading
    case unavailable(SyncFailure)

    /// 1 to 6 as in §3; loading and unavailable sit outside the list (no cached data).
    var precedenceLevel: Int {
        switch self {
        case .signInRejected, .queryRejected, .invalidSite, .accountNotConfirmed: 1
        case .unconfigured: 2
        case .failedPastBudget: 3
        case .stale: 4
        case .failedWithinBudget: 5
        case .fresh: 6
        case .loading, .unavailable: 0
        }
    }

    var needsAction: Bool { precedenceLevel == 1 || precedenceLevel == 2 }

    /// Past the freshness budget: (3) and (4) dim the status item.
    var isPastBudget: Bool { precedenceLevel == 3 || precedenceLevel == 4 }

    var fetchedAt: Date? {
        switch self {
        case .failedPastBudget(_, let date), .stale(let date), .failedWithinBudget(_, let date), .fresh(let date): date
        default: nil
        }
    }

    /// Resolves the first condition that holds (§3 precedence).
    static func resolve(_ sync: SyncState, now: Date, refreshMinutes: Int) -> SyncCondition {
        let rejection = [sync.lastFailure, sync.standingRejection]
            .compactMap { $0 }
            .filter(\.needsAction)
            .min { $0.actionOrder < $1.actionOrder }
        switch rejection {
        case .signInRejected(let kind)?: return .signInRejected(kind)
        case .queryRejected(let message)?: return .queryRejected(message: message)
        case .invalidConfiguration?: return .invalidSite
        default: break
        }
        if case .notConfirmed(let reason) = sync.identity, sync.snapshot != nil {
            return .accountNotConfirmed(reason)
        }
        if case .missing(let parts) = sync.configuration {
            return .unconfigured(parts)
        }
        guard let snapshot = sync.snapshot else {
            return sync.lastFailure.map { .unavailable($0) } ?? .loading
        }
        let freshness = FreshnessPolicy.evaluate(fetchedAt: snapshot.fetchedAt, now: now, refreshMinutes: refreshMinutes)
        let transient = sync.lastFailure.flatMap { $0.needsAction ? nil : $0 }
        switch (transient, freshness.isStale) {
        case (let failure?, true): return .failedPastBudget(failure, fetchedAt: snapshot.fetchedAt)
        case (nil, true): return .stale(fetchedAt: snapshot.fetchedAt)
        case (let failure?, false): return .failedWithinBudget(failure, fetchedAt: snapshot.fetchedAt)
        case (nil, false): return .fresh(fetchedAt: snapshot.fetchedAt)
        }
    }
}
