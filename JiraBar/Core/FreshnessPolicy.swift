import Foundation

/// Whether the last successful fetch is still inside its freshness budget (A6).
enum Freshness: Hashable, Sendable {
    case fresh(age: TimeInterval)
    case stale(age: TimeInterval)

    var age: TimeInterval {
        switch self {
        case .fresh(let age), .stale(let age): age
        }
    }

    var isStale: Bool {
        if case .stale = self { true } else { false }
    }
}

/// The freshness budget: twice the refresh interval, never under 10 minutes (A6).
/// The budget is a design input only; it never renders as copy (`STATE-05`, `HON-02`).
enum FreshnessPolicy {
    static let minimumBudget: TimeInterval = 10 * 60

    static func budget(refreshMinutes: Int) -> TimeInterval {
        max(2 * RefreshInterval.seconds(forMinutes: refreshMinutes), minimumBudget)
    }

    /// Fresh while the age is under the budget, stale from the budget on. A `fetchedAt` in the
    /// future (clock skew) counts as fresh and just now.
    static func evaluate(fetchedAt: Date, now: Date, refreshMinutes: Int) -> Freshness {
        let age = max(0, now.timeIntervalSince(fetchedAt))
        return age < budget(refreshMinutes: refreshMinutes) ? .fresh(age: age) : .stale(age: age)
    }
}
