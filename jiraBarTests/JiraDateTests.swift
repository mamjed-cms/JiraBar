import Foundation
import Testing

struct JiraDateTests {
    @Test(arguments: [
        ("2026-12-22", 2026, 12, 22),
        ("2024-02-29", 2024, 2, 29),
        ("2000-01-01", 2000, 1, 1),
    ])
    func parsesValidDays(text: String, year: Int, month: Int, day: Int) throws {
        let parsed = try #require(JiraDate.day(from: text))
        #expect(parsed.year == year)
        #expect(parsed.month == month)
        #expect(parsed.day == day)
        #expect(parsed.description == text)
    }

    @Test(arguments: ["2026-02-30", "2025-02-29", "2026-13-01", "2026-12-1", "26-12-22", "garbage", "", "2026/12/22"])
    func rejectsInvalidDays(text: String) {
        #expect(JiraDate.day(from: text) == nil)
    }

    @Test func nilDayStringIsNil() {
        #expect(JiraDate.day(from: nil) == nil)
    }

    @Test func dayArithmeticCrossesMonthAndYear() throws {
        let start = try #require(JiraDay(string: "2026-12-30"))
        #expect(start.adding(days: 3).description == "2027-01-02")
        #expect(start.days(until: try #require(JiraDay(string: "2027-01-02"))) == 3)
        #expect(start.adding(days: -30).description == "2026-11-30")
    }

    @Test func leapDayArithmetic() throws {
        let day = try #require(JiraDay(string: "2028-02-28"))
        #expect(day.adding(days: 1).description == "2028-02-29")
        #expect(day.adding(days: 2).description == "2028-03-01")
    }

    @Test func localDayDependsOnTimeZone() throws {
        // 2026-12-22 03:30 UTC is still the 21st in New York and already the 22nd in Tokyo.
        let moment = try #require(JiraDate.timestamp(from: "2026-12-22T03:30:00.000+0000"))
        var newYork = Calendar(identifier: .gregorian)
        newYork.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        var tokyo = Calendar(identifier: .gregorian)
        tokyo.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))

        #expect(JiraDay(containing: moment, in: newYork).description == "2026-12-21")
        #expect(JiraDay(containing: moment, in: tokyo).description == "2026-12-22")
    }

    @Test func dayRoundTripsThroughCodable() throws {
        let day = try #require(JiraDay(string: "2026-12-24"))
        let data = try JSONEncoder().encode(day)
        #expect(String(decoding: data, as: UTF8.self) == "\"2026-12-24\"")
        #expect(try JSONDecoder().decode(JiraDay.self, from: data) == day)
    }

    @Test(arguments: [
        ("2026-12-22T09:30:00.000+0000", 1_797_931_800.0),
        ("2026-12-22T09:30:00+0000", 1_797_931_800.0),
        ("2026-12-22T10:30:00.000+0100", 1_797_931_800.0),
        ("2026-12-22T04:30:00.000-05:00", 1_797_931_800.0),
        ("2026-12-22T09:30:00Z", 1_797_931_800.0),
        ("2026-12-22T09:30:00.250+0000", 1_797_931_800.25),
    ])
    func parsesTimestamps(text: String, expected: TimeInterval) throws {
        let date = try #require(JiraDate.timestamp(from: text))
        #expect(abs(date.timeIntervalSince1970 - expected) < 0.001)
    }

    @Test(arguments: [
        "2026-12-22", "2026-12-22T09:30", "2026-12-22T25:00:00.000+0000", "2026-12-22T09:30:00.000",
        "2026-12-22T09:30:00.000+00", "2026-12-22T09:30:00.+0000", "yesterday", "",
    ])
    func rejectsMalformedTimestamps(text: String) {
        #expect(JiraDate.timestamp(from: text) == nil)
    }
}
