import Foundation

/// Builders for issue records used across the policy tests.
enum TestIssues {
    static let myDigest = "digest-of-me"
    static let colleagueDigest = "digest-of-colleague"

    static let me = IssueAssignee(displayName: "Avery Quinn", identityDigest: myDigest)
    static let colleague = IssueAssignee(displayName: "Sam Rivera", identityDigest: colleagueDigest)

    static let today = JiraDay(year: 2026, month: 12, day: 22)!

    static func issue(
        _ key: String,
        summary: String? = nil,
        status: String = "To Do",
        stage: WorkflowStage = .toDo,
        assignee: IssueAssignee? = me,
        priority: String? = "Medium",
        dueInDays: Int? = nil,
        updated: Date? = nil,
        transitions: [TransitionOption] = []
    ) -> IssueRecord {
        IssueRecord(
            key: key,
            summary: summary ?? "Summary of \(key)",
            statusName: status,
            stage: stage,
            typeName: "Task",
            projectName: "Project",
            assignee: assignee,
            priorityName: priority,
            due: dueInDays.map { today.adding(days: $0) },
            updated: updated,
            transitions: transitions
        )
    }

    static func calendar(_ identifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier) ?? .gmt
        return calendar
    }
}
