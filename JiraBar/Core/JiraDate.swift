import Foundation

/// A calendar day as Jira sends it in `duedate` (`yyyy-MM-dd`): no time of day and no time zone.
///
/// Comparisons and day arithmetic are pure integer maths on the proleptic Gregorian calendar, so
/// they never depend on a time zone or a daylight-saving change. Only `init(containing:in:)` reads a
/// time zone: it decides which local day a moment falls on (§2.5, "on the local calendar day").
struct JiraDay: Hashable, Comparable, Sendable, CustomStringConvertible {
    let year: Int
    let month: Int
    let day: Int

    /// `nil` when the components do not name a real day (for example 2026-02-30).
    init?(year: Int, month: Int, day: Int) {
        guard (1...12).contains(month), day >= 1, day <= Self.daysInMonth(year: year, month: month) else {
            return nil
        }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Parses `yyyy-MM-dd` exactly.
    init?(string: String) {
        let parts = string.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy(\.isASCIIDigit) }),
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        self.init(year: year, month: month, day: day)
    }

    /// The local calendar day that contains `date` in `calendar`'s time zone.
    init(containing date: Date, in calendar: Calendar) {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(ordinal: Self.ordinal(
            year: components.year ?? 1970,
            month: components.month ?? 1,
            day: components.day ?? 1
        ))
    }

    /// Days since 1970-01-01.
    var ordinal: Int { Self.ordinal(year: year, month: month, day: day) }

    /// Whole days from `self` to `other`; positive when `other` is later.
    func days(until other: JiraDay) -> Int { other.ordinal - ordinal }

    func adding(days: Int) -> JiraDay { JiraDay(ordinal: ordinal + days) }

    /// Noon of this day in `calendar`, for display formatting only.
    func noon(in calendar: Calendar) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
    }

    var description: String {
        let y = String(year)
        let m = month < 10 ? "0\(month)" : "\(month)"
        let d = day < 10 ? "0\(day)" : "\(day)"
        return "\(y)-\(m)-\(d)"
    }

    static func < (lhs: JiraDay, rhs: JiraDay) -> Bool { lhs.ordinal < rhs.ordinal }

    // MARK: - Civil calendar arithmetic (Howard Hinnant's days-from-civil algorithm)

    private init(ordinal: Int) {
        let z = ordinal + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        self.year = yoe + era * 400 + (m <= 2 ? 1 : 0)
        self.month = m
        self.day = d
    }

    private static func ordinal(year: Int, month: Int, day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (month + 9) % 12
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    private static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 2:
            let leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
            return leap ? 29 : 28
        case 4, 6, 9, 11:
            return 30
        default:
            return 31
        }
    }
}

extension JiraDay: Codable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        guard let day = JiraDay(string: string) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a yyyy-MM-dd day: \(string)")
        }
        self = day
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

/// Parsers for the two date shapes Jira sends. Pure and Foundation-only.
enum JiraDate {
    /// `duedate`: `yyyy-MM-dd`, a local calendar day.
    static func day(from string: String?) -> JiraDay? {
        guard let string else { return nil }
        return JiraDay(string: string.trimmingCharacters(in: .whitespaces))
    }

    /// `updated`: `yyyy-MM-dd'T'HH:mm:ss.SSSZ`, for example `2026-12-22T09:30:00.000+0000`.
    /// The fraction is optional; the offset may be `Z`, `±HHmm` or `±HH:mm`.
    static func timestamp(from string: String?) -> Date? {
        guard let trimmed = string?.trimmingCharacters(in: .whitespaces), !trimmed.isEmpty else { return nil }
        let halves = trimmed.split(separator: "T", maxSplits: 1, omittingEmptySubsequences: false)
        guard halves.count == 2, let day = JiraDay(string: String(halves[0])) else { return nil }

        var rest = Substring(halves[1])
        guard let hour = takeNumber(&rest, digits: 2), rest.popFirst() == ":",
              let minute = takeNumber(&rest, digits: 2), rest.popFirst() == ":",
              let second = takeNumber(&rest, digits: 2),
              hour < 24, minute < 60, second <= 60
        else { return nil }

        var fraction = 0.0
        if rest.first == "." {
            rest.removeFirst()
            let digits = rest.prefix(while: \.isASCIIDigit)
            guard !digits.isEmpty, let value = Double("0." + digits) else { return nil }
            fraction = value
            rest.removeFirst(digits.count)
        }

        guard let offsetSeconds = parseOffset(rest) else { return nil }
        let seconds = Double(day.ordinal) * 86_400
            + Double(hour * 3600 + minute * 60 + second)
            + fraction
            - Double(offsetSeconds)
        return Date(timeIntervalSince1970: seconds)
    }

    private static func takeNumber(_ text: inout Substring, digits: Int) -> Int? {
        let head = text.prefix(digits)
        guard head.count == digits, head.allSatisfy(\.isASCIIDigit), let value = Int(head) else { return nil }
        text.removeFirst(digits)
        return value
    }

    private static func parseOffset(_ text: Substring) -> Int? {
        if text == "Z" { return 0 }
        guard let sign = text.first, sign == "+" || sign == "-" else { return nil }
        let digits = text.dropFirst().filter { $0 != ":" }
        guard digits.count == 4, digits.allSatisfy(\.isASCIIDigit),
              let hours = Int(digits.prefix(2)), let minutes = Int(digits.suffix(2)),
              hours < 24, minutes < 60
        else { return nil }
        let total = hours * 3600 + minutes * 60
        return sign == "-" ? -total : total
    }
}

private extension Character {
    var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
