import Foundation

/// Converts the "refresh rate" preference (minutes) into a timer interval. Pure and Foundation-only.
enum RefreshInterval {
    static let minimumMinutes = 1
    static let maximumMinutes = 1440

    /// Clamps to 1...1440 minutes so a zero or negative stored value can never create a busy-loop timer
    /// and a huge one cannot overflow.
    static func seconds(forMinutes minutes: Int) -> TimeInterval {
        TimeInterval(min(maximumMinutes, max(minimumMinutes, minutes)) * 60)
    }
}
