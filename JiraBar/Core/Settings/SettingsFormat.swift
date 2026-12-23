import Foundation

/// Locale, calendar and time zone for Settings copy, injected so tests use a fixed clock and locale.
struct SettingsFormat: Hashable, Sendable {
    var locale: Locale
    var calendar: Calendar
    var timeZone: TimeZone

    static var current: SettingsFormat {
        SettingsFormat(locale: .current, calendar: .current, timeZone: .current)
    }

    /// `{time}`: a short local time ("12:04").
    func time(_ date: Date) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar)
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// `{age}`: the issue window's relative wording ("2 min ago", "just now").
    func age(since date: Date, now: Date) -> String {
        PopoverCopy.age(since: date, now: now, locale: locale, calendar: calendar)
    }
}
