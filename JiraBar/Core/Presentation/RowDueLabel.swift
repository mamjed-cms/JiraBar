import Foundation

/// The due date in words (§4.3, §4.4): the trailing label on a collapsed row ("1d late", "Today",
/// "Thu", "Jan 8") and the due phrase on line 2 of the expanded row ("Overdue by 1 day").
/// Local calendar days only (A18), so a change of time zone or the clock re-ranks without a request.
enum RowDueLabel {
    /// Days after today that show the short weekday ("Thu"); later dates show day and month.
    static let weekdayWindow = 6

    /// The trailing due of a collapsed row, or `nil` for a done issue or no due date.
    static func trailing(
        _ due: JiraDay?, stage: WorkflowStage, today: JiraDay, locale: Locale, calendar: Calendar
    ) -> String? {
        guard let due, !stage.isDone else { return nil }
        let days = today.days(until: due)
        switch days {
        case ..<0: return "\(-days)d late"
        case 0: return "Today"
        case 1: return "Tomorrow"
        case 2...weekdayWindow: return format(due, today: today, locale: locale, calendar: calendar, weekdayOnly: true)
        default: return format(due, today: today, locale: locale, calendar: calendar, weekdayOnly: false)
        }
    }

    /// Line 2's due phrase: "Overdue by 1 day", "Due today", "Due tomorrow", "Due in 2 days",
    /// "Due Fri, Dec 25", or "No due date". The OD9 window reads in the reason's own words (§2.5).
    static func phrase(_ due: JiraDay?, today: JiraDay, locale: Locale, calendar: Calendar) -> String {
        guard let due else { return "No due date" }
        let days = today.days(until: due)
        switch days {
        case ..<0: return -days == 1 ? "Overdue by 1 day" : "Overdue by \(-days) days"
        case 0: return "Due today"
        case 1: return "Due tomorrow"
        case 2: return "Due in 2 days"
        default:
            guard let date = due.noon(in: calendar) else { return "Due \(due)" }
            var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                .weekday(.abbreviated).day().month(.abbreviated)
            if showsYear(due, today: today) { style = style.year() }
            return "Due \(date.formatted(style))"
        }
    }

    static func isOverdue(_ due: JiraDay?, today: JiraDay) -> Bool {
        guard let due else { return false }
        return today.days(until: due) < 0
    }

    /// The year shows only when the date is not in the current or the next calendar year (§4.4).
    static func showsYear(_ due: JiraDay, today: JiraDay) -> Bool {
        due.year != today.year && due.year != today.year + 1
    }

    private static func format(
        _ due: JiraDay, today: JiraDay, locale: Locale, calendar: Calendar, weekdayOnly: Bool
    ) -> String {
        guard let date = due.noon(in: calendar) else { return due.description }
        let base = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        if weekdayOnly { return date.formatted(base.weekday(.abbreviated)) }
        var style = base.day().month(.abbreviated)
        if showsYear(due, today: today) { style = style.year() }
        return date.formatted(style)
    }
}

/// How an overdue due label shows on an unselected "Needs you" row (§8 Q13, OD 2026-12-22).
enum OverdueDueForm: Hashable, Sendable {
    /// The owner's version: the label in system red.
    case redText
    /// The fallback when red text misses 4.5:1: `.primary` semibold text with a small red
    /// `calendar.badge.exclamationmark` before it.
    case badgeSymbol
}

/// The Q13 decision and the WCAG measurement it rests on (A11Y-01).
enum OverdueDueStyle {
    /// WCAG 2.2 AA for normal-size text.
    static let minimumTextContrast = 4.5
    static let badgeSymbol = "calendar.badge.exclamationmark"

    /// The form that ships. `OverdueContrastTests` measures the resolved `systemRed` against the
    /// popover background stand-in (`windowBackgroundColor`) in light and dark and fails when this
    /// constant disagrees with `form(lightContrast:darkContrast:)`.
    static let shipped: OverdueDueForm = .badgeSymbol

    /// Red text only when it meets 4.5:1 in both appearances; otherwise the badge form.
    static func form(lightContrast: Double, darkContrast: Double) -> OverdueDueForm {
        min(lightContrast, darkContrast) >= minimumTextContrast ? .redText : .badgeSymbol
    }

    /// WCAG relative luminance of an sRGB colour with components in 0...1.
    static func relativeLuminance(red: Double, green: Double, blue: Double) -> Double {
        func linear(_ c: Double) -> Double {
            c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// WCAG contrast ratio of two relative luminances, from 1 to 21.
    static func contrastRatio(_ first: Double, _ second: Double) -> Double {
        (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }
}
