import Foundation

/// Converts the "refresh rate" preference (minutes) into a timer interval. Pure and Foundation-only.
enum RefreshInterval {
    static let minimumMinutes = 1

    /// Clamps to at least one minute so a zero or negative stored value can never create a busy-loop timer.
    static func seconds(forMinutes minutes: Int) -> TimeInterval {
        TimeInterval(max(minimumMinutes, minutes) * 60)
    }
}
