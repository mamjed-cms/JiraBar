import Foundation

/// Why a query is shown as written instead of as filters (§3.2).
enum AsWrittenReason: Hashable, Sendable {
    /// A top-level `OR` or `NOT`.
    case orOrNot
    /// No condition maps to a facet.
    case noFilterMatches
    /// Unbalanced quotes or brackets, or another shape JiraBar can't read.
    case unreadable
}

/// How a stored or pasted query reads in the builder (§3.2, §6).
enum IssueFilterReading: Hashable, Sendable {
    /// Every condition maps to a facet (and any sort is the builder's).
    case filters(IssueFilter)
    /// At least one condition maps, and at least one condition or the sort does not; those are kept.
    case partly(IssueFilter)
    /// The facets can't show it; it runs exactly as written.
    case asWritten(AsWrittenReason)

    /// The builder state, or `nil` when the query is shown as written.
    var filter: IssueFilter? {
        switch self {
        case .filters(let filter), .partly(let filter): filter
        case .asWritten: nil
        }
    }
}

/// Reads and writes the builder state to the existing `jql` string (OD-S1, §2.3, §6.1). Pure.
enum IssueFilterJQL {
    static let builderSort = "updated DESC"

    // MARK: - Writing

    /// What to store: `""` for the defaults (OD-Q7), `nil` when the state restricts nothing (OD-Q12),
    /// otherwise the generated text.
    static func write(_ filter: IssueFilter) -> String? {
        if filter.isUnrestricted { return nil }
        if filter == .defaults { return "" }
        return text(filter)
    }

    /// The generated JQL: clauses in facet order joined with ` AND `, then the kept conditions in their
    /// original order, then ` ORDER BY ` and the sort. The defaults give `DefaultQuery.myOpenIssues`.
    static func text(_ filter: IssueFilter) -> String {
        var clauses: [String] = []
        if let id = filter.savedFilterID { clauses.append("filter = \(id)") }
        switch filter.assignee {
        case .me: clauses.append("assignee = currentUser()")
        case .unassigned: clauses.append("assignee is EMPTY")
        case .anyone: break
        }
        switch filter.status {
        case .unresolved: clauses.append("resolution = Unresolved")
        case .toDo: clauses.append("statusCategory = \"To Do\"")
        case .inProgress: clauses.append("statusCategory = \"In Progress\"")
        case .done: clauses.append("statusCategory = Done")
        case .any: break
        }
        if let clause = listClause("project", filter.projects) { clauses.append(clause) }
        if let clause = listClause("type", filter.issueTypes) { clauses.append(clause) }
        if let clause = listClause("priority", filter.priorities) { clauses.append(clause) }
        switch filter.due {
        case .overdue: clauses.append("duedate < startOfDay()")
        case .next7Days: clauses.append("duedate <= endOfDay(\"+7d\")")
        case .any: break
        }
        if filter.watching { clauses.append("watcher = currentUser()") }
        if filter.reportedByMe { clauses.append("reporter = currentUser()") }
        if filter.updatedInLast7Days { clauses.append("updated >= \"-7d\"") }
        clauses.append(contentsOf: filter.keptConditions)
        let sort = "ORDER BY \(filter.keptSort ?? builderSort)"
        return clauses.isEmpty ? sort : clauses.joined(separator: " AND ") + " " + sort
    }

    private static func listClause(_ field: String, _ values: [String]) -> String? {
        switch values.count {
        case 0: nil
        case 1: "\(field) = \(JQLClauses.quote(values[0]))"
        default: "\(field) in (\(values.map(JQLClauses.quote).joined(separator: ", ")))"
        }
    }

    // MARK: - Reading

    /// Reads a stored or pasted query. Empty or white space reads as the defaults (OD-Q7). Opening
    /// Settings never writes, so this never changes what a condition means.
    static func read(_ stored: String) -> IssueFilterReading {
        if stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .filters(.defaults) }
        guard let split = JQLClauses.split(stored) else { return .asWritten(.unreadable) }
        if split.hasOrOrNot { return .asWritten(.orOrNot) }

        var filter = IssueFilter.unrestricted
        var set = Set<Facet>()
        var mapped = 0
        for segment in split.segments {
            if let condition = JQLClauses.condition(segment.tokens),
               let facet = apply(condition, to: &filter, alreadySet: set) {
                set.insert(facet)
                mapped += 1
            } else {
                filter.keptConditions.append(segment.text)
            }
        }
        if let sort = split.sort, !isBuilderSort(sort) { filter.keptSort = sort }

        if split.segments.isEmpty { return filter.keptSort == nil ? .filters(filter) : .partly(filter) }
        if mapped == 0 { return .asWritten(.noFilterMatches) }
        return filter.hasKeptParts ? .partly(filter) : .filters(filter)
    }

    private static func isBuilderSort(_ sort: String) -> Bool {
        let words = sort.split(whereSeparator: \.isWhitespace).map { $0.lowercased() }
        return words == ["updated", "desc"]
    }

    private enum Facet: Hashable {
        case savedFilter, assignee, status, projects, issueTypes, priorities, due, watching, reporter, updated
    }

    /// Applies one condition to the facet it maps to, unless that facet is already set (a second
    /// condition on the same facet is kept as written). Returns the facet it set.
    private static func apply(
        _ condition: JQLClauses.Condition,
        to filter: inout IssueFilter,
        alreadySet: Set<Facet>
    ) -> Facet? {
        guard let (facet, change) = mapping(condition), !alreadySet.contains(facet) else { return nil }
        change(&filter)
        return facet
    }

    private static func mapping(
        _ condition: JQLClauses.Condition
    ) -> (Facet, (inout IssueFilter) -> Void)? {
        let field = condition.field
        let op = condition.op
        let values = condition.values
        let single = values.count == 1 && !condition.isList ? values[0] : nil

        switch field {
        case "filter":
            guard op == "=", let text = single?.text, let id = Int(text), id > 0 else { return nil }
            return (.savedFilter, { $0.savedFilterID = id })
        case "assignee":
            if isCurrentUser(condition) { return (.assignee, { $0.assignee = .me }) }
            if op == "is", let word = single, case .word(let text) = word, text.lowercased() == "empty" {
                return (.assignee, { $0.assignee = .unassigned })
            }
            return nil
        case "resolution":
            guard op == "=", let text = single?.text, text.lowercased() == "unresolved" else { return nil }
            return (.status, { $0.status = .unresolved })
        case "statuscategory":
            guard op == "=", let text = single?.text else { return nil }
            switch text.lowercased() {
            case "to do": return (.status, { $0.status = .toDo })
            case "in progress": return (.status, { $0.status = .inProgress })
            case "done": return (.status, { $0.status = .done })
            default: return nil
            }
        case "project", "space":
            guard let list = valueList(condition) else { return nil }
            return (.projects, { $0.projects = list })
        case "type", "issuetype", "worktype":
            guard let list = valueList(condition) else { return nil }
            return (.issueTypes, { $0.issueTypes = list })
        case "priority":
            guard let list = valueList(condition) else { return nil }
            return (.priorities, { $0.priorities = list })
        case "duedate", "due":
            guard let value = single else { return nil }
            if op == "<", value.isCall("startOfDay") { return (.due, { $0.due = .overdue }) }
            if op == "<=", case .function(let name, let arguments) = value, name.lowercased() == "endofday",
               arguments.count == 1, let argument = arguments[0].text, argument == "+7d" || argument == "+7" {
                return (.due, { $0.due = .next7Days })
            }
            return nil
        case "watcher":
            guard op == "=", single?.isCall("currentUser") == true else { return nil }
            return (.watching, { $0.watching = true })
        case "reporter":
            guard op == "=", single?.isCall("currentUser") == true else { return nil }
            return (.reporter, { $0.reportedByMe = true })
        case "updated":
            guard op == ">=", let text = single?.text, ["-7d", "-1w"].contains(text.lowercased()) else { return nil }
            return (.updated, { $0.updatedInLast7Days = true })
        default:
            return nil
        }
    }

    private static func isCurrentUser(_ condition: JQLClauses.Condition) -> Bool {
        guard condition.values.count == 1, condition.values[0].isCall("currentUser") else { return false }
        return (condition.op == "=" && !condition.isList) || (condition.op == "in" && condition.isList)
    }

    /// `= value` or `in (values)` with plain or quoted values: ordered, unique, as read.
    private static func valueList(_ condition: JQLClauses.Condition) -> [String]? {
        let isSingle = condition.op == "=" && !condition.isList && condition.values.count == 1
        let isList = condition.op == "in" && condition.isList
        guard isSingle || isList else { return nil }
        var result: [String] = []
        for value in condition.values {
            guard let text = value.text, !text.isEmpty else { return nil }
            if !result.contains(text) { result.append(text) }
        }
        return result.isEmpty ? nil : result
    }
}
