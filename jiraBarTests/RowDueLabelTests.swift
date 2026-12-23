import Foundation
import Testing

/// The trailing due (§4.4) and line 2's due phrase (§4.3), on local calendar days.
struct RowDueLabelTests {
    private let calendar = TestIssues.calendar("America/New_York")
    private let locale = Locale(identifier: "en_US")
    private let today = TestIssues.today

    private func trailing(_ days: Int?, stage: WorkflowStage = .toDo, from day: JiraDay? = nil) -> String? {
        let base = day ?? today
        return RowDueLabel.trailing(days.map { base.adding(days: $0) }, stage: stage, today: base, locale: locale, calendar: calendar)
    }

    @Test func trailingLabels() {
        #expect(trailing(-1) == "1d late")
        #expect(trailing(-12) == "12d late")
        #expect(trailing(0) == "Today")
        #expect(trailing(1) == "Tomorrow")
        #expect(trailing(2) == "Thu")
        #expect(trailing(nil) == nil)
        #expect(trailing(-3, stage: .done) == nil)
    }

    @Test("Today + 6 shows the weekday; today + 7 shows day and month")
    func weekdayWindowEdge() {
        #expect(trailing(6) == "Mon")
        #expect(trailing(7) == "Dec 29")
    }

    @Test("The year shows only outside the current and next calendar year")
    func yearOnlyWhenFar() {
        #expect(trailing(17) == "Jan 8")
        let farDay = JiraDay(year: 2028, month: 3, day: 1)
        #expect(RowDueLabel.trailing(farDay, stage: .toDo, today: today, locale: locale, calendar: calendar) == "Mar 1, 2028")
    }

    @Test("Across a year end: 31 December looks at 1 January as tomorrow")
    func yearEnd() throws {
        let newYearsEve = try #require(JiraDay(year: 2026, month: 12, day: 31))
        #expect(trailing(1, from: newYearsEve) == "Tomorrow")
        #expect(trailing(-1, from: newYearsEve) == "1d late")
        #expect(trailing(8, from: newYearsEve) == "Jan 8")
    }

    @Test("Across midnight the same due date reads one day later")
    func midnight() throws {
        let lateEvening = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 23, minute: 58)))
        let afterMidnight = lateEvening.addingTimeInterval(3 * 60)
        let due = today.adding(days: 1)
        let before = JiraDay(containing: lateEvening, in: calendar)
        let after = JiraDay(containing: afterMidnight, in: calendar)
        #expect(RowDueLabel.trailing(due, stage: .toDo, today: before, locale: locale, calendar: calendar) == "Tomorrow")
        #expect(RowDueLabel.trailing(due, stage: .toDo, today: after, locale: locale, calendar: calendar) == "Today")
    }

    @Test func duePhrases() {
        func phrase(_ days: Int?) -> String {
            RowDueLabel.phrase(days.map { today.adding(days: $0) }, today: today, locale: locale, calendar: calendar)
        }
        #expect(phrase(-1) == "Overdue by 1 day")
        #expect(phrase(-4) == "Overdue by 4 days")
        #expect(phrase(0) == "Due today")
        #expect(phrase(1) == "Due tomorrow")
        #expect(phrase(2) == "Due in 2 days")
        #expect(phrase(3) == "Due Fri, Dec 25")
        #expect(phrase(nil) == "No due date")
    }

    @Test func overdueIsBeforeToday() {
        #expect(RowDueLabel.isOverdue(today.adding(days: -1), today: today))
        #expect(!RowDueLabel.isOverdue(today, today: today))
        #expect(!RowDueLabel.isOverdue(nil, today: today))
    }
}
