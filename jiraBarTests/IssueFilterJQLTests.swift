import Testing

/// Settings DESIGN §6.2, RT-01 to RT-25: the reader and writer behind the builder.
@Suite struct IssueFilterJQLTests {
    @Test("RT-01 an empty query reads as the defaults, which write empty")
    func emptyQueryIsTheDefaults() {
        #expect(IssueFilterJQL.read("") == .filters(.defaults))
        #expect(IssueFilterJQL.write(.defaults) == "")
    }

    @Test("RT-02 white space reads as the defaults")
    func whiteSpaceIsTheDefaults() {
        #expect(IssueFilterJQL.read("  \n ") == .filters(.defaults))
    }

    @Test("RT-03 the default query reads as the defaults and is written byte for byte")
    func defaultQueryRoundTrips() {
        #expect(IssueFilterJQL.read(DefaultQuery.myOpenIssues) == .filters(.defaults))
        #expect(IssueFilterJQL.text(.defaults) == DefaultQuery.myOpenIssues)
    }

    @Test("RT-04 field names, keywords and functions compare case-insensitively")
    func caseAndSpacingAreFree() {
        let text = "assignee=currentUser() and resolution = unresolved order by updated desc"
        #expect(IssueFilterJQL.read(text) == .filters(.defaults))
    }

    @Test("RT-05 no sort reads as the builder's sort; the next write stores empty")
    func missingSortIsTheBuilderSort() throws {
        let reading = IssueFilterJQL.read("assignee = currentUser() AND resolution = Unresolved")
        #expect(reading == .filters(.defaults))
        let filter = try #require(reading.filter)
        #expect(IssueFilterJQL.write(filter) == "")
    }

    @Test("RT-06 each preset writes its column, reads back, and matches", arguments: QueryPreset.allCases)
    func presetsRoundTrip(preset: QueryPreset) {
        let expected: String = switch preset {
        case .myOpenIssues: ""
        case .reportedByMe: "resolution = Unresolved AND reporter = currentUser() ORDER BY updated DESC"
        case .watching: "resolution = Unresolved AND watcher = currentUser() ORDER BY updated DESC"
        case .recentlyUpdated: "assignee = currentUser() AND updated >= \"-7d\" ORDER BY updated DESC"
        }
        #expect(IssueFilterJQL.write(preset.filter) == expected)
        let text = IssueFilterJQL.text(preset.filter)
        #expect(IssueFilterJQL.read(text) == .filters(preset.filter))
        #expect(QueryPreset.matching(preset.filter) == preset)
        #expect(StartFromSelection(preset.filter) == .preset(preset))
    }

    @Test("RT-07 the status choices", arguments: [
        (IssueFilter.Status.toDo, "assignee = currentUser() AND statusCategory = \"To Do\" ORDER BY updated DESC"),
        (.inProgress, "assignee = currentUser() AND statusCategory = \"In Progress\" ORDER BY updated DESC"),
        (.done, "assignee = currentUser() AND statusCategory = Done ORDER BY updated DESC"),
        (.any, "assignee = currentUser() ORDER BY updated DESC"),
    ])
    func statusChoices(status: IssueFilter.Status, expected: String) {
        var filter = IssueFilter.defaults
        filter.status = status
        #expect(IssueFilterJQL.write(filter) == expected)
        #expect(IssueFilterJQL.read(expected) == .filters(filter))
    }

    @Test("RT-08 the assignee choices", arguments: [
        (IssueFilter.Assignee.unassigned, "assignee is EMPTY AND resolution = Unresolved ORDER BY updated DESC"),
        (.anyone, "resolution = Unresolved ORDER BY updated DESC"),
    ])
    func assigneeChoices(assignee: IssueFilter.Assignee, expected: String) {
        var filter = IssueFilter.defaults
        filter.assignee = assignee
        #expect(IssueFilterJQL.write(filter) == expected)
    }

    @Test("RT-09 the due choices", arguments: [
        (IssueFilter.Due.overdue, "assignee = currentUser() AND resolution = Unresolved AND duedate < startOfDay() ORDER BY updated DESC"),
        (.next7Days, "assignee = currentUser() AND resolution = Unresolved AND duedate <= endOfDay(\"+7d\") ORDER BY updated DESC"),
    ])
    func dueChoices(due: IssueFilter.Due, expected: String) {
        var filter = IssueFilter.defaults
        filter.due = due
        #expect(IssueFilterJQL.write(filter) == expected)
    }

    @Test("RT-10 lists are quoted, one value with =, several with in")
    func listClauses() {
        var filter = IssueFilter.defaults
        filter.projects = ["ABC"]
        #expect(IssueFilterJQL.text(filter).contains("AND project = \"ABC\" ORDER BY"))
        filter.projects = ["ABC", "MOB"]
        filter.issueTypes = ["Bug", "Story"]
        filter.priorities = ["High"]
        #expect(IssueFilterJQL.text(filter)
            == "assignee = currentUser() AND resolution = Unresolved AND project in (\"ABC\", \"MOB\") AND type in (\"Bug\", \"Story\") AND priority = \"High\" ORDER BY updated DESC")
    }

    @Test("RT-11 a saved filter alone, and narrowed")
    func savedFilter() {
        #expect(IssueFilterJQL.write(.savedFilter(10100)) == "filter = 10100 ORDER BY updated DESC")
        var narrowed = IssueFilter.savedFilter(10100)
        narrowed.assignee = .me
        #expect(IssueFilterJQL.write(narrowed) == "filter = 10100 AND assignee = currentUser() ORDER BY updated DESC")
        #expect(StartFromSelection(.savedFilter(10100)) == .savedFilter(10100))
        #expect(StartFromSelection(narrowed) == .custom)
    }

    @Test("RT-12 every facet set writes in clause order")
    func clauseOrder() {
        let filter = IssueFilter(
            savedFilterID: 10100, assignee: .me, status: .unresolved,
            projects: ["ABC", "MOB"], issueTypes: ["Bug"], priorities: ["Highest", "High"],
            due: .next7Days, watching: true, reportedByMe: true, updatedInLast7Days: true
        )
        #expect(IssueFilterJQL.write(filter)
            == "filter = 10100 AND assignee = currentUser() AND resolution = Unresolved AND project in (\"ABC\", \"MOB\") AND type = \"Bug\" AND priority in (\"Highest\", \"High\") AND duedate <= endOfDay(\"+7d\") AND watcher = currentUser() AND reporter = currentUser() AND updated >= \"-7d\" ORDER BY updated DESC")
    }

    @Test("RT-13 every builder state round-trips to a distinct text")
    func everyStateRoundTrips() {
        let lists: [[String]] = [[], ["ABC"], ["ABC", "MOB"]]
        let types: [[String]] = [[], ["Bug"], ["Bug", "Story"]]
        let priorities: [[String]] = [[], ["High"], ["Highest", "High"]]
        var texts = Set<String>()
        var count = 0
        var unrestricted = 0
        for assignee in IssueFilter.Assignee.allCases {
            for status in IssueFilter.Status.allCases {
                for due in IssueFilter.Due.allCases {
                    for switches in 0..<8 {
                        for projects in lists {
                            for issueTypes in types {
                                for priority in priorities {
                                    for saved in [nil, 10100] as [Int?] {
                                        let state = IssueFilter(
                                            savedFilterID: saved, assignee: assignee, status: status,
                                            projects: projects, issueTypes: issueTypes, priorities: priority,
                                            due: due, watching: switches & 1 != 0,
                                            reportedByMe: switches & 2 != 0, updatedInLast7Days: switches & 4 != 0
                                        )
                                        count += 1
                                        guard let written = IssueFilterJQL.write(state) else {
                                            unrestricted += 1
                                            #expect(state.isUnrestricted)
                                            continue
                                        }
                                        let text = IssueFilterJQL.text(state)
                                        #expect(written == (state == .defaults ? "" : text))
                                        #expect(IssueFilterJQL.read(text) == .filters(state))
                                        texts.insert(text)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        #expect(count == 19_440)
        #expect(unrestricted == 1)
        #expect(texts.count == count - 1)
    }

    static func unrestricted(_ change: (inout IssueFilter) -> Void) -> IssueFilter {
        var filter = IssueFilter.unrestricted
        change(&filter)
        return filter
    }

    static let spellings: [(String, IssueFilter)] = [
        ("space = ABC", unrestricted { $0.projects = ["ABC"] }),
        ("issuetype = Bug", unrestricted { $0.issueTypes = ["Bug"] }),
        ("workType in (Bug)", unrestricted { $0.issueTypes = ["Bug"] }),
        ("due < startOfDay()", unrestricted { $0.due = .overdue }),
        ("dueDate <= endOfDay(\"+7\")", unrestricted { $0.due = .next7Days }),
        ("updated >= -7d", unrestricted { $0.updatedInLast7Days = true }),
        ("updated >= \"-1w\"", unrestricted { $0.updatedInLast7Days = true }),
        ("assignee in (currentUser())", unrestricted { $0.assignee = .me }),
        ("statusCategory = 'To Do'", unrestricted { $0.status = .toDo }),
        ("filter = \"10100\"", unrestricted { $0.savedFilterID = 10100 }),
        ("project = 'ABC'", unrestricted { $0.projects = ["ABC"] }),
        ("priority = High", unrestricted { $0.priorities = ["High"] }),
    ]

    @Test("RT-14 other spellings map to the same facet value", arguments: spellings)
    func alternativeSpellings(text: String, expected: IssueFilter) {
        #expect(IssueFilterJQL.read(text) == .filters(expected))
    }

    @Test("RT-15 a name with a quote mark is escaped and reads back")
    func quotedNames() {
        var filter = IssueFilter.unrestricted
        filter.issueTypes = ["Bug \"legacy\""]
        let text = IssueFilterJQL.text(filter)
        #expect(text.hasPrefix("type = \"Bug \\\"legacy\\\"\""))
        #expect(IssueFilterJQL.read(text) == .filters(filter))
        filter.issueTypes = ["back\\slash"]
        #expect(IssueFilterJQL.read(IssueFilterJQL.text(filter)) == .filters(filter))
    }

    @Test("RT-16 kept conditions survive a facet change, after the facet clauses")
    func keptConditionsSurvive() throws {
        let reading = IssueFilterJQL.read("assignee = currentUser() AND sprint in openSprints() ORDER BY updated DESC")
        guard case .partly(var filter) = reading else {
            Testing.Issue.record("Expected .partly, got \(reading)")
            return
        }
        #expect(filter.assignee == .me)
        #expect(filter.status == .any)
        #expect(filter.keptConditions == ["sprint in openSprints()"])
        filter.watching = true
        #expect(IssueFilterJQL.write(filter)
            == "assignee = currentUser() AND watcher = currentUser() AND sprint in openSprints() ORDER BY updated DESC")
    }

    @Test("RT-17 another sort is kept as written")
    func keptSort() {
        let reading = IssueFilterJQL.read("project = ABC ORDER BY duedate ASC")
        var expected = IssueFilter.unrestricted
        expected.projects = ["ABC"]
        expected.keptSort = "duedate ASC"
        #expect(reading == .partly(expected))
        #expect(IssueFilterJQL.write(expected) == "project = \"ABC\" ORDER BY duedate ASC")
        #expect(StartFromSelection(expected) == .custom)
    }

    @Test("RT-18 conditions the facets can't show are kept exactly", arguments: [
        "statusCategory != Done",
        "statusCategory in (\"To Do\", \"In Progress\")",
        "resolution is EMPTY",
        "assignee was currentUser()",
        "project != ABC",
        "updated >= -14d",
        "duedate <= endOfDay(\"+3d\")",
        "filter = \"Team sprint\"",
    ])
    func keptExactly(condition: String) {
        let reading = IssueFilterJQL.read("assignee = currentUser() AND \(condition)")
        var expected = IssueFilter.unrestricted
        expected.assignee = .me
        expected.keptConditions = [condition]
        #expect(reading == .partly(expected))
    }

    @Test("RT-19 a second condition on the same facet is kept")
    func secondConditionIsKept() {
        let reading = IssueFilterJQL.read("assignee = currentUser() AND assignee is EMPTY AND resolution = Unresolved")
        var expected = IssueFilter.defaults
        expected.keptConditions = ["assignee is EMPTY"]
        #expect(reading == .partly(expected))
    }

    @Test("RT-20 a bracketed group is one kept condition")
    func bracketedGroupIsKept() {
        let reading = IssueFilterJQL.read("(project = ABC OR project = MOB) AND assignee = currentUser()")
        var expected = IssueFilter.unrestricted
        expected.assignee = .me
        expected.keptConditions = ["(project = ABC OR project = MOB)"]
        #expect(reading == .partly(expected))
    }

    @Test("RT-21 AND inside quotes does not split")
    func noSplitInsideQuotes() {
        let reading = IssueFilterJQL.read("summary ~ \"this AND that\" AND assignee = currentUser()")
        var expected = IssueFilter.unrestricted
        expected.assignee = .me
        expected.keptConditions = ["summary ~ \"this AND that\""]
        #expect(reading == .partly(expected))
    }

    @Test("RT-22 queries shown as written", arguments: [
        ("assignee = currentUser() OR reporter = currentUser()", AsWrittenReason.orOrNot),
        ("NOT project = ABC", .orOrNot),
        ("sprint in openSprints() ORDER BY rank", .noFilterMatches),
        ("summary ~ \"oops", .unreadable),
        ("(project = ABC", .unreadable),
    ])
    func asWritten(text: String, reason: AsWrittenReason) {
        #expect(IssueFilterJQL.read(text) == .asWritten(reason))
    }

    @Test("RT-23 a query that restricts nothing writes nothing")
    func unrestrictedWritesNothing() throws {
        let filter = try #require(IssueFilterJQL.read("ORDER BY updated DESC").filter)
        #expect(IssueFilterJQL.read("ORDER BY updated DESC") == .filters(filter))
        #expect(filter.isUnrestricted)
        #expect(IssueFilterJQL.write(filter) == nil)
        #expect(IssueFilterJQL.write(.unrestricted) == nil)
    }

    @Test("RT-24 kept conditions are written back byte for byte in their order")
    func keptBytes() throws {
        let odd = "Sprint   IN  openSprints( )"
        let other = "labels  =  'front end'"
        var filter = try #require(IssueFilterJQL.read("\(odd) and assignee = currentUser() AND \(other)").filter)
        #expect(filter.keptConditions == [odd, other])
        filter.priorities = ["High"]
        filter.due = .overdue
        let written = try #require(IssueFilterJQL.write(filter))
        #expect(written.hasSuffix("AND \(odd) AND \(other) ORDER BY updated DESC"))
    }

    @Test("RT-25 the defaults write empty however they are reached")
    func defaultsAlwaysWriteEmpty() {
        var workspace = QueryWorkspace(stored: "project = ABC")
        workspace.start(from: .preset(.myOpenIssues))
        #expect(workspace.stored == "")
        workspace = QueryWorkspace(stored: "assignee = currentUser() OR reporter = currentUser()")
        workspace.useMyOpenIssues()
        #expect(workspace.stored == "")
        workspace = QueryWorkspace(stored: "assignee = currentUser() AND watcher = currentUser()")
        var filter = workspace.filter ?? .defaults
        filter.watching = false
        filter.status = .unresolved
        workspace.setFacets(filter)
        #expect(workspace.stored == "")
    }
}
