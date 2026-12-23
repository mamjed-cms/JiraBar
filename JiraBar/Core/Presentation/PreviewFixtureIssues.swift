#if DEBUG
import Foundation

/// Fictional people, sites and issues for the fixtures (§7.1 "Fixed data"). Nothing here comes from a
/// real Jira site, account or person.
enum PreviewFixtureIssues {
    struct Person: Sendable {
        let displayName: String
        let accountId: String
        let username: String

        func assignee(_ instance: JiraInstanceType) -> IssueAssignee {
            IssueAssignee(
                displayName: displayName,
                identityDigest: instance == .cloud
                    ? SignedInIdentity.digest(cloudAccountId: accountId)
                    : SignedInIdentity.digest(serverUsername: username)
            )
        }

        func identity(_ instance: JiraInstanceType) -> SignedInIdentity {
            instance == .cloud ? .cloud(accountId: accountId) : .server(username: username)
        }
    }

    static let avery = Person(displayName: "Avery Quinn", accountId: "fixture-avery-quinn", username: "aquinn")
    static let sam = Person(displayName: "Sam Rivera", accountId: "fixture-sam-rivera", username: "srivera")
    static let noor = Person(displayName: "Noor Haddad", accountId: "fixture-noor-haddad", username: "nhaddad")

    static let cloudSite = "acme.atlassian.net"
    static let serverSite = "jira.acme.example"

    // MARK: - Transitions, in Jira's order

    static let fromToDo = [
        TransitionOption(id: "11", name: "Start progress", targetStatus: "In Progress"),
        TransitionOption(id: "31", name: "Done", targetStatus: "Done"),
    ]
    static let fromInProgress = [
        TransitionOption(id: "21", name: "Start review", targetStatus: "In Review"),
        TransitionOption(id: "31", name: "Done", targetStatus: "Done"),
        TransitionOption(id: "41", name: "Stop progress", targetStatus: "To Do"),
    ]
    static let fromInReview = [
        TransitionOption(id: "51", name: "Approve", targetStatus: "Done"),
        TransitionOption(id: "61", name: "Request changes", targetStatus: "In Progress"),
    ]
    static let fromDone = [
        TransitionOption(id: "71", name: "Reopen", targetStatus: "To Do"),
    ]

    /// The stage a fixture status name belongs to, for scripted moves.
    static func stage(forStatus name: String) -> WorkflowStage {
        switch name {
        case "In Progress", "In Review": .inProgress
        case "To Do", "Backlog": .toDo
        case "Done": .done
        default: .unknown
        }
    }

    static func transitions(forStatus name: String) -> [TransitionOption] {
        switch name {
        case "In Progress": fromInProgress
        case "In Review": fromInReview
        case "Done": fromDone
        default: fromToDo
        }
    }

    // MARK: - Builder

    struct Spec: Sendable {
        var key: String
        var summary: String
        var status: String
        var type: String
        var project: String
        var assignee: Person?
        var priority: String?
        /// Days from the fixtures' today; `nil` for no due date.
        var due: Int?
        /// Minutes before the fixtures' `now`; `nil` for no change time.
        var updatedMinutesAgo: Double?
    }

    static func record(_ spec: Spec, instance: JiraInstanceType, today: JiraDay, now: Date) -> IssueRecord {
        IssueRecord(
            key: spec.key,
            summary: spec.summary,
            statusName: spec.status,
            stage: stage(forStatus: spec.status),
            typeName: spec.type,
            projectName: spec.project,
            assignee: spec.assignee?.assignee(instance),
            priorityName: spec.priority,
            due: spec.due.map { today.adding(days: $0) },
            updated: spec.updatedMinutesAgo.map { now.addingTimeInterval(-$0 * 60) },
            transitions: transitions(forStatus: spec.status)
        )
    }

    // MARK: - The base set (`exceptions`)

    static let exceptions: [Spec] = [
        Spec(key: "ABC-123", summary: "Fix login redirect loop after SSO timeout", status: "In Progress", type: "Bug",
             project: "Accounts", assignee: avery, priority: "Highest", due: -1, updatedMinutesAgo: 180),
        Spec(key: "OPS-88", summary: "Rotate staging certificates", status: "To Do", type: "Task",
             project: "Platform Ops", assignee: avery, priority: "Medium", due: 0, updatedMinutesAgo: 1440),
        Spec(key: "ABC-131", summary: "Migrate settings to grouped form", status: "In Progress", type: "Story",
             project: "Accounts", assignee: avery, priority: "Medium", due: nil, updatedMinutesAgo: 45),
        Spec(key: "WEB-57", summary: "Fix dark mode contrast on pricing page", status: "In Review", type: "Bug",
             project: "Web", assignee: noor, priority: "Medium", due: 6, updatedMinutesAgo: 120),
        Spec(key: "WEB-42", summary: "Update cookie banner copy", status: "To Do", type: "Task",
             project: "Web", assignee: sam, priority: "High", due: -2, updatedMinutesAgo: 4320),
        Spec(key: "ABC-128", summary: "Add retry to webhook delivery", status: "To Do", type: "Story",
             project: "Accounts", assignee: avery, priority: "Low", due: 7, updatedMinutesAgo: 1500),
        Spec(key: "OPS-91", summary: "Archive old build artifacts", status: "To Do", type: "Task",
             project: "Platform Ops", assignee: nil, priority: "Medium", due: 1, updatedMinutesAgo: 300),
        Spec(key: "ABC-135", summary: "Add audit log export", status: "Backlog", type: "Story",
             project: "Accounts", assignee: avery, priority: "Medium", due: nil, updatedMinutesAgo: 2880),
        Spec(key: "ABC-119", summary: "Remove legacy feature flags", status: "Done", type: "Task",
             project: "Accounts", assignee: avery, priority: "Low", due: nil, updatedMinutesAgo: 1400),
        Spec(key: "OPS-77", summary: "Document on-call handover", status: "Done", type: "Task",
             project: "Platform Ops", assignee: avery, priority: "Medium", due: -9, updatedMinutesAgo: 5760),
    ]

    /// One issue needs you (ABC-123); nine others.
    static var normal: [Spec] {
        exceptions.map { spec in
            var spec = spec
            if spec.key == "OPS-88" { spec.due = 5 }
            return spec
        }
    }

    /// Nothing needs you; a colleague's overdue issue still shows its reason as plain text.
    static var allClear: [Spec] {
        normal.map { spec in
            var spec = spec
            if spec.key == "ABC-123" { spec.priority = "Medium"; spec.due = 9 }
            return spec
        }
    }

    /// Nothing needs you; two of yours use the custom priority "Urgent".
    static var unrankedPriority: [Spec] {
        allClear.map { spec in
            var spec = spec
            if spec.key == "ABC-131" || spec.key == "ABC-135" { spec.priority = "Urgent" }
            return spec
        }
    }

    /// The base set on the older Server default priority scheme.
    static var serverExceptions: [Spec] {
        let names = ["Highest": "Blocker", "High": "Critical", "Medium": "Major", "Low": "Minor"]
        return exceptions.map { spec in
            var spec = spec
            spec.priority = spec.priority.flatMap { names[$0] }
            return spec
        }
    }

    /// The base set plus title and key matches for the find fixtures.
    static var findSet: [Spec] {
        exceptions + [
            Spec(key: "ABC-1401", summary: "Résumé upload fails on Safari", status: "To Do", type: "Bug",
                 project: "Accounts", assignee: sam, priority: "Medium", due: nil, updatedMinutesAgo: 600),
            Spec(key: "ABC-1404", summary: "Handle UTF-8 filenames in uploads", status: "To Do", type: "Bug",
                 project: "Accounts", assignee: avery, priority: "Low", due: nil, updatedMinutesAgo: 900),
            Spec(key: "WEB-60", summary: "Show login errors inline on the sign-in form", status: "In Progress", type: "Story",
                 project: "Web", assignee: noor, priority: "Medium", due: 4, updatedMinutesAgo: 75),
        ]
    }

    /// Due dates that cross midnight: 22, 24 and 25 December.
    static let midnight: [Spec] = [
        Spec(key: "OPS-95", summary: "Renew the wildcard TLS certificate", status: "To Do", type: "Task",
             project: "Platform Ops", assignee: avery, priority: "Medium", due: 2, updatedMinutesAgo: 600),
        Spec(key: "ABC-141", summary: "Send the release notes to support", status: "To Do", type: "Task",
             project: "Accounts", assignee: avery, priority: "Low", due: 3, updatedMinutesAgo: 700),
        Spec(key: "WEB-61", summary: "Freeze the marketing site for the holidays", status: "In Progress", type: "Task",
             project: "Web", assignee: avery, priority: "Medium", due: 0, updatedMinutesAgo: 200),
        Spec(key: "ABC-131", summary: "Migrate settings to grouped form", status: "In Progress", type: "Story",
             project: "Accounts", assignee: avery, priority: "Medium", due: nil, updatedMinutesAgo: 45),
        Spec(key: "ABC-119", summary: "Remove legacy feature flags", status: "Done", type: "Task",
             project: "Accounts", assignee: avery, priority: "Low", due: nil, updatedMinutesAgo: 1400),
    ]

    /// Every field that can be missing is missing somewhere.
    static let nullFields: [Spec] = [
        Spec(key: "ABC-150", summary: "Investigate flaky checkout test", status: "To Do", type: "Bug",
             project: "Accounts", assignee: nil, priority: nil, due: nil, updatedMinutesAgo: nil),
        Spec(key: "OPS-96", summary: "Write the capacity plan for Q1", status: "In Progress", type: "Task",
             project: "Platform Ops", assignee: avery, priority: nil, due: nil, updatedMinutesAgo: nil),
        Spec(key: "WEB-63", summary: "Tidy the footer links", status: "Backlog", type: "Task",
             project: "Web", assignee: sam, priority: nil, due: nil, updatedMinutesAgo: 90),
        Spec(key: "WEB-64", summary: "Remove the old logo files", status: "Done", type: "Task",
             project: "Web", assignee: nil, priority: nil, due: nil, updatedMinutesAgo: nil),
    ]

    static let longSummary = String((
        "Investigate why the nightly export job intermittently times out for tenants with more than fifty thousand "
            + "archived projects, and propose a pagination change that keeps the export under the fifteen minute "
            + "window without increasing memory use on the shared worker pool or the read replica load"
    ).prefix(255))

    /// 255-character summary, 17-character key, long status and priority names, every trailing row item.
    static var longStrings: [Spec] {
        [
            Spec(key: "PLATFORMOPS-12345", summary: longSummary, status: "In Progress", type: "Technical investigation",
                 project: "Platform Operations and Reliability", assignee: avery,
                 priority: "Needs triage by the incident commander", due: -12, updatedMinutesAgo: 20),
            Spec(key: "PLATFORMOPS-12346", summary: longSummary, status: "Waiting for Security Review Sign-off From Platform Governance",
                 type: "Task", project: "Platform Operations and Reliability", assignee: sam,
                 priority: "Highest", due: 1, updatedMinutesAgo: 60),
        ] + Array(exceptions.prefix(4)) + exceptions.filter { $0.status == "Done" }
    }

    /// A short detail and a detail that fills every line, beside the same list.
    static var detailExtremes: [Spec] {
        exceptions + [
            Spec(key: "OPS-97", summary: "Bump SDK", status: "To Do", type: "Task",
                 project: "Platform Ops", assignee: avery, priority: "Low", due: nil, updatedMinutesAgo: 30),
            Spec(key: "ABC-160", summary: longSummary, status: "In Progress", type: "Bug",
                 project: "Accounts", assignee: avery, priority: "Highest", due: -3, updatedMinutesAgo: 15),
        ]
    }

    /// 200 issues, about one in thirteen needing you.
    static var veryMany: [Spec] {
        let statuses = ["To Do", "In Progress", "In Review", "Backlog", "Done"]
        let summaries = [
            "Audit service account permissions", "Reduce cold start time of the API", "Add tracing to the billing worker",
            "Clean up unused feature toggles", "Document the incident review template", "Upgrade the queue client",
            "Split the settings page into sections", "Cache the pricing table", "Retry failed webhook deliveries",
            "Rename legacy analytics events", "Index the search history table",
        ]
        let people: [Person?] = [avery, avery, sam, noor, nil]
        let priorities = ["Medium", "Low", "Medium", "Lowest", "Low"]
        return (0..<200).map { index in
            let assignee = people[index % people.count]
            let isUrgent = index % 13 == 0
            return Spec(
                key: "\(["ABC", "OPS", "WEB"][index % 3])-\(2000 + index)",
                summary: "\(summaries[index % summaries.count]) (\(index + 1))",
                status: statuses[index % statuses.count],
                type: index % 4 == 0 ? "Bug" : "Task",
                project: ["Accounts", "Platform Ops", "Web"][index % 3],
                assignee: isUrgent ? avery : assignee,
                priority: priorities[index % priorities.count],
                due: isUrgent ? (index % 2 == 0 ? -1 : 0) : (index % 7) + 5,
                updatedMinutesAgo: Double(30 + index * 17)
            )
        }
    }
}
#endif
