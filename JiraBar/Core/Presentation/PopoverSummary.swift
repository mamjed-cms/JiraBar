import Foundation

/// Everything `PopoverSummary` reads: the sync state and Jira data from the store, plus the window's
/// own state (selection, find, the done-stage sections expanded during this open).
struct PopoverInput: Sendable {
    var sync: SyncState
    var authKind: JiraAuthKind
    /// `{site}`: `acme.atlassian.net` or the Server host.
    var site: String
    var refreshMinutes: Int
    var now: Date
    var calendar: Calendar
    var locale: Locale
    var markers: [String: ChangeMarker] = [:]
    /// Kept by issue key, apart from the snapshot, so outcomes survive the refresh (§2.7.4).
    var moves: [String: MoveOutcome] = [:]
    var selection: RowID?
    var findText: String = ""
    /// Find is open (typing or ⌘F); non-empty find text also opens it.
    var isFindOpen: Bool = false
    /// Done-stage sections expanded during this open; all start collapsed on every open (§2.7.11).
    var expandedSections: Set<String> = []
    var hasUpdate: Bool = false
    /// Fixture launch only: "Fixture · {state}" in the footnote row.
    var fixtureName: String?
}

/// The whole window, resolved from one input (§6.3): the header (status line by the §3 precedence,
/// the anchor or the find field), the statement block, the sections and rows, the expanded row,
/// the status item and the announcements. Copy comes from `PopoverCopy`, so every string is testable
/// without views.
struct PopoverSummary: Hashable, Sendable {
    var condition: SyncCondition
    /// E3; `nil` when empty (unconfigured, unavailable without cache).
    var statusLine: StatusLine?
    /// E10; hidden behind the find field while find is open.
    var anchor: AnchorContent
    var isFindOpen: Bool
    /// The anchor's body and buttons, or a find statement, at the top of the list region.
    var statement: StatementContent?
    /// `false` in the no-list states (unconfigured, empty query, unavailable without cache).
    var showsList: Bool
    /// Typing and ⌘F open find; never in the no-list states (§2.6).
    var findAvailable: Bool
    var sections: [ListSection]
    /// The selected row's expansion (OD-V1), or `nil`.
    var expansion: Expansion?
    var placeholderRowCount: Int
    var cappedNotice: CappedNotice?
    var statusItem: StatusItemContent
    /// The visible selection, or `nil`.
    var selection: RowID?
    /// The ↑↓ stops in list order: issue rows, the key row and done-stage titles (§2.6).
    var visibleRows: [RowID]
    /// What Return does.
    var defaultCommand: PopoverCommand?
    /// The field ⌘, focuses: the one the current problem names (§2.6).
    var settingsFocus: SettingsFocus?
    var hasUpdate: Bool
    var fixtureLabel: String?
    /// Spoken once when the window opens in this state.
    var openAnnouncement: String?
    /// The count sentence, announced when it changes while the window is open.
    var countAnnouncement: String?
    var ranked: RankedIssues
    /// The done-stage section holding the selection; the window keeps it expanded (§2.7.11).
    var selectionSectionID: String?

    var expandedIssue: ExpandedIssue? {
        if case .issue(let issue)? = expansion { issue } else { nil }
    }

    /// Issue keys among the stops, in list order (the input to `SelectionPolicy`).
    var visibleIssueKeys: [String] {
        visibleRows.compactMap { if case .issue(let key) = $0 { key } else { nil } }
    }

    /// A visible row by id.
    func row(_ id: RowID) -> ListRow? {
        sections.lazy.flatMap(\.rows).first { $0.id == id }
    }

    /// The done-stage section an issue belongs to, collapsed or not.
    func doneSectionID(ofIssue key: String) -> String? {
        ranked.stageGroups.first { $0.stage.isDone && $0.issues.contains { $0.key == key } }
            .map(Builder.sectionID)
    }

    // MARK: - Resolution

    static func make(_ input: PopoverInput) -> PopoverSummary {
        let condition = SyncCondition.resolve(input.sync, now: input.now, refreshMinutes: input.refreshMinutes)
        let snapshot = input.sync.snapshot
        let today = JiraDay(containing: input.now, in: input.calendar)
        let ranked = snapshot.map {
            NeedsYouPolicy.rank($0.issues, identityDigest: input.sync.identity.digest, isCapped: $0.isCapped, today: today)
        } ?? .empty
        return Builder(input: input, condition: condition, ranked: ranked, today: today).summary()
    }

    /// Announcements for a change while the window is open (A11Y-08). Routine unchanged refreshes say
    /// nothing (X1); a failure inside the budget is announced only for a user-clicked Refresh.
    static func changeAnnouncements(from old: PopoverSummary, to new: PopoverSummary, userInitiated: Bool) -> [String] {
        var result: [String] = []
        if let count = new.countAnnouncement, count != old.countAnnouncement {
            result.append(count)
        }
        if new.condition != old.condition, let line = new.statusLine {
            switch new.condition.precedenceLevel {
            case 1, 3, 4: result.append(line.text)
            case 5 where userInitiated: result.append(line.text)
            default: break
            }
        }
        if new.visibleRows.isEmpty, !old.visibleRows.isEmpty, new.showsList, new.isFindOpen {
            result.append(PopoverCopy.noMatchesAnnouncement)
        }
        return result
    }
}

// MARK: - Builder

private struct Builder {
    let input: PopoverInput
    let condition: SyncCondition
    let ranked: RankedIssues
    let today: JiraDay

    private var snapshot: IssueSnapshot? { input.sync.snapshot }
    private var site: String { input.site }
    private var findText: String { input.findText.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var shownCount: Int { snapshot?.issues.count ?? 0 }

    static func sectionID(_ group: StageGroup) -> String { "status:\(group.statusName)" }

    private func age(_ date: Date) -> String {
        PopoverCopy.age(since: date, now: input.now, locale: input.locale, calendar: input.calendar)
    }

    private func spokenAge(_ date: Date) -> String {
        PopoverCopy.spokenAge(since: date, now: input.now, locale: input.locale, calendar: input.calendar)
    }

    /// No list: unconfigured, empty query, and unavailable without cache (action-needed causes included).
    private var noList: Bool {
        if case .unconfigured = condition { return true }
        guard let snapshot else { return condition != .loading }
        return snapshot.issues.isEmpty
    }

    /// The listed data is older than its budget: the anchor turns to the past tense under any condition.
    private var isPastBudget: Bool {
        guard let snapshot else { return false }
        return FreshnessPolicy.evaluate(fetchedAt: snapshot.fetchedAt, now: input.now, refreshMinutes: input.refreshMinutes).isStale
    }

    func summary() -> PopoverSummary {
        let noList = noList
        let findOpen = !noList && (input.isFindOpen || !findText.isEmpty)
        var sections = noList ? [] : baseSections()

        // A selected issue inside a collapsed done-stage section expands it (§2.7.11).
        let forced: String? = {
            guard case .issue(let key)? = input.selection else { return nil }
            return sections.first { $0.isDoneStage && $0.rows.contains { $0.id == .issue(key) } }?.id
        }()
        for index in sections.indices where sections[index].isDoneStage {
            let id = sections[index].id
            let open = input.expandedSections.contains(id) || id == forced || !findText.isEmpty
            sections[index].isCollapsed = !open
        }

        var stops: [RowID] = []
        for section in sections {
            if section.isDoneStage { stops.append(.section(section.id)) }
            if !section.isCollapsed { stops.append(contentsOf: section.rows.map(\.id)) }
        }

        let selection: RowID?
        if let chosen = input.selection, stops.contains(chosen) {
            selection = chosen
        } else if findText.isEmpty, let first = ranked.needsYou.first, !noList {
            selection = .issue(first.key)
        } else {
            selection = nil
        }

        // Red (or the Q13 badge) only on an unselected row; rows of collapsed sections are emptied.
        for index in sections.indices {
            sections[index].rows = sections[index].isCollapsed ? [] : sections[index].rows.map { row in
                var row = row
                if case .due(let text, true)? = row.trailing, row.id == selection {
                    row.trailing = .due(text: text, isAlert: false)
                }
                return row
            }
        }

        let (anchor, stateStatement) = anchorAndStatement()
        let statement = findOpen ? findStatement(hasStops: !stops.isEmpty) : stateStatement
        let line = statusLine()

        return PopoverSummary(
            condition: condition,
            statusLine: line,
            anchor: anchor,
            isFindOpen: findOpen,
            statement: statement,
            showsList: !noList,
            findAvailable: !noList,
            sections: sections,
            expansion: expansion(for: selection),
            placeholderRowCount: condition == .loading ? 3 : 0,
            cappedNotice: noList ? nil : cappedNotice(),
            statusItem: StatusItemContent.make(
                condition: condition, ranked: snapshot == nil ? nil : ranked, identity: input.sync.identity,
                authKind: input.authKind, site: site, now: input.now,
                locale: input.locale, calendar: input.calendar
            ),
            selection: selection,
            visibleRows: stops,
            defaultCommand: defaultCommand(selection: selection, statement: statement),
            settingsFocus: settingsFocus(line: line, statement: stateStatement),
            hasUpdate: input.hasUpdate,
            fixtureLabel: fixtureLabel,
            openAnnouncement: openAnnouncement(line: line, anchor: anchor),
            countAnnouncement: countAnnouncement(),
            ranked: ranked,
            selectionSectionID: forced
        )
    }

    private var fixtureLabel: String? {
        #if DEBUG
        input.fixtureName.map(PopoverCopy.fixtureLabel)
        #else
        nil
        #endif
    }

    // MARK: Status line (E3)

    private func statusLine() -> StatusLine? {
        let refreshing = input.sync.isRefreshing
        func attention(_ text: String, symbol: String, button: HeaderButton, detail: String? = nil) -> StatusLine {
            StatusLine(text: text, detailText: detail, symbol: symbol, emphasis: .attention, button: refreshing ? .progress : button)
        }
        func quiet(_ text: String) -> StatusLine {
            StatusLine(text: text, detailText: nil, symbol: nil, emphasis: .quiet, button: refreshing ? .progress : .none)
        }

        switch condition {
        case .unconfigured, .unavailable:
            return nil
        case .signInRejected(let rejection):
            guard snapshot != nil else { return nil }
            return attention(PopoverCopy.statusSignInRejected(rejection, kind: input.authKind),
                             symbol: PopoverSymbols.signInRejected, button: .openSettings(.credential))
        case .queryRejected(let message):
            guard snapshot != nil else { return nil }
            return attention(PopoverCopy.statusQueryRejected, symbol: PopoverSymbols.warning,
                             button: .openSettings(.query), detail: message)
        case .invalidSite:
            guard snapshot != nil else { return nil }
            return attention(PopoverCopy.statusInvalidSite, symbol: PopoverSymbols.warning, button: .openSettings(.site))
        case .accountNotConfirmed(let reason):
            let focus: SettingsFocus = reason == .serverDoesNotReport ? .username : .credential
            return attention(PopoverCopy.statusAccountNotConfirmed, symbol: PopoverSymbols.accountNotConfirmed,
                             button: .openSettings(focus))
        case .loading:
            return StatusLine(text: PopoverCopy.statusLoading(site: site), detailText: nil, symbol: nil,
                              emphasis: .quiet, button: .progress)
        case .failedPastBudget(let failure, let fetchedAt):
            return attention(PopoverCopy.statusFailed(failure, site: site, age: age(fetchedAt)),
                             symbol: PopoverSymbols.failure(failure), button: .refresh, detail: retryDetail(failure))
        case .stale(let fetchedAt):
            return attention(PopoverCopy.statusStale(age: age(fetchedAt)), symbol: PopoverSymbols.stale, button: .refresh)
        case .failedWithinBudget(let failure, let fetchedAt):
            if let notice = moveNotice(allowRefreshFailed: true) { return notice }
            return quiet(PopoverCopy.statusFailed(failure, site: site, age: age(fetchedAt)))
        case .fresh(let fetchedAt):
            if let notice = moveNotice(allowRefreshFailed: false) { return notice }
            return quiet(PopoverCopy.statusUpdated(age: age(fetchedAt), cappedShown: ranked.isCapped ? shownCount : nil))
        }
    }

    private func retryDetail(_ failure: SyncFailure) -> String? {
        guard case .rateLimited(let retryAt) = failure else { return nil }
        return PopoverCopy.retryAt(retryAt, locale: input.locale, calendar: input.calendar)
    }

    /// A transient move outcome replaces the status line of (5) and (6) only (§3).
    private func moveNotice(allowRefreshFailed: Bool) -> StatusLine? {
        let listed = Set(snapshot?.issues.map(\.key) ?? [])
        for (key, outcome) in input.moves.sorted(by: { $0.key < $1.key }) {
            if case .succeeded(_, false) = outcome, !listed.contains(key) {
                return StatusLine(text: PopoverCopy.statusMovedLeftList(key), detailText: nil, symbol: nil,
                                  emphasis: .quiet, button: input.sync.isRefreshing ? .progress : .none)
            }
        }
        guard allowRefreshFailed else { return nil }
        for (key, outcome) in input.moves.sorted(by: { $0.key < $1.key }) where outcome == .succeededRefreshFailed {
            return StatusLine(text: PopoverCopy.statusMovedRefreshFailed(key), detailText: nil, symbol: nil,
                              emphasis: .quiet, button: input.sync.isRefreshing ? .progress : .refresh)
        }
        return nil
    }

    // MARK: Anchor (E10) and statement block

    private func anchorAndStatement() -> (AnchorContent, StatementContent?) {
        if case .unconfigured(let missing) = condition {
            return (AnchorContent(text: PopoverCopy.unconfiguredTitle), unconfigured(missing))
        }
        guard let snapshot else {
            switch condition {
            case .unavailable(let failure): return unavailable(failure)
            case .signInRejected(let rejection): return unavailable(.signInRejected(rejection))
            case .queryRejected(let message): return unavailable(.queryRejected(message: message))
            case .invalidSite: return unavailable(.invalidConfiguration)
            default: return (AnchorContent(text: PopoverCopy.anchorPlaceholder, isPlaceholder: true), nil)
            }
        }
        if snapshot.issues.isEmpty {
            return (AnchorContent(text: PopoverCopy.emptyTitle),
                    StatementContent(kind: .emptyQuery, lines: [PopoverCopy.emptyLine], buttons: [settingsButton(.query, prominent: true)]))
        }
        switch input.sync.identity {
        case .notConfirmed(let reason):
            return notConfirmed(reason)
        case .checking:
            return (AnchorContent(text: PopoverCopy.checkingTitle),
                    StatementContent(kind: .identityChecking, lines: [PopoverCopy.checkingLine], buttons: [tryAgainButton]))
        case .known:
            if !ranked.needsYou.isEmpty {
                return (AnchorContent(text: PopoverCopy.needYouAnchor(
                    ranked.needsYou.count, lowerBound: ranked.isLowerBound, pastTense: isPastBudget
                )), nil)
            }
            return allClear()
        }
    }

    private func findStatement(hasStops: Bool) -> StatementContent? {
        guard !findText.isEmpty, !hasStops else { return nil }
        if snapshot == nil {
            return StatementContent(kind: .findStillLoading, lines: [PopoverCopy.stillLoadingLine], buttons: [])
        }
        return StatementContent(kind: .findNoMatch, lines: [PopoverCopy.noMatchLine(findText)], buttons: [])
    }

    private func settingsButton(_ focus: SettingsFocus?, prominent: Bool) -> CommandButton {
        CommandButton(title: PopoverCopy.openSettings, command: .route(.settings(focus: focus)), isProminent: prominent)
    }

    private var tryAgainButton: CommandButton {
        CommandButton(title: PopoverCopy.tryAgain, command: .tryAgain, isProminent: true)
    }

    private func unconfigured(_ missing: [MissingPart]) -> StatementContent {
        let focus: SettingsFocus? = switch missing.first {
        case .site?: .site
        case .credential?: .credential
        case nil: nil
        }
        return StatementContent(
            kind: .unconfigured, lines: [PopoverCopy.unconfiguredLine(missing, kind: input.authKind)],
            buttons: [settingsButton(focus, prominent: true)]
        )
    }

    private func unavailable(_ failure: SyncFailure) -> (AnchorContent, StatementContent?) {
        func block(_ lines: [String], _ buttons: [CommandButton]) -> StatementContent {
            StatementContent(kind: .unavailable, lines: lines, buttons: buttons)
        }
        switch failure {
        case .offline:
            return (AnchorContent(text: PopoverCopy.offlineTitle), block([PopoverCopy.offlineLine], [tryAgainButton]))
        case .hostUnreachable:
            return (AnchorContent(text: PopoverCopy.unreachableTitle(site: site)),
                    block([PopoverCopy.unreachableLine], [tryAgainButton, settingsButton(.site, prominent: false)]))
        case .server(let code):
            return (AnchorContent(text: PopoverCopy.serverErrorTitle(code: code)), block([PopoverCopy.tryLaterLine], [tryAgainButton]))
        case .unreadable:
            return (AnchorContent(text: PopoverCopy.unreadableTitle), block([PopoverCopy.tryLaterLine], [tryAgainButton]))
        case .rateLimited(let retryAt):
            return (AnchorContent(text: PopoverCopy.rateLimitedTitle),
                    block([PopoverCopy.retryAt(retryAt, locale: input.locale, calendar: input.calendar)], [tryAgainButton]))
        case .signInRejected(let rejection):
            let title = rejection == .refused ? PopoverCopy.refusedTitle : PopoverCopy.signInRejectedTitle(kind: input.authKind)
            return (AnchorContent(text: title), block([PopoverCopy.fixSignInLine], [settingsButton(.credential, prominent: true)]))
        case .queryRejected(let message):
            return (AnchorContent(text: PopoverCopy.queryRejectedTitle),
                    block(message.map { [$0] } ?? [], [settingsButton(.query, prominent: true)]))
        case .invalidConfiguration:
            return (AnchorContent(text: PopoverCopy.invalidSiteTitle),
                    block([PopoverCopy.invalidSiteLine], [settingsButton(.site, prominent: true)]))
        }
    }

    private func notConfirmed(_ reason: NotConfirmedReason) -> (AnchorContent, StatementContent?) {
        let serverToken = reason == .serverDoesNotReport
        return (AnchorContent(text: PopoverCopy.notConfirmedTitle), StatementContent(
            kind: .accountNotConfirmed,
            lines: [serverToken ? PopoverCopy.notConfirmedServerTokenLine : PopoverCopy.notConfirmedLine],
            buttons: [
                settingsButton(serverToken ? .username : .credential, prominent: true),
                CommandButton(title: PopoverCopy.tryAgain, command: .tryAgain, isProminent: false),
            ]
        ))
    }

    private func allClear() -> (AnchorContent, StatementContent?) {
        let past = isPastBudget
        let scheme = ranked.scheme
        if ranked.isCapped {
            var lines = [PopoverCopy.cappedScope(shown: shownCount, scheme: scheme, pastTense: past)]
            if !ranked.unranked.isEmpty { lines.append(PopoverCopy.unrankedLine(ranked.unranked)) }
            return (AnchorContent(text: past ? PopoverCopy.allClearStaleTitle : PopoverCopy.allClearCappedTitle),
                    StatementContent(kind: past ? .allClearStale : .allClearCapped, lines: lines, buttons: []))
        }
        let scope = PopoverCopy.allClearScope(count: shownCount, scheme: scheme, pastTense: past)
        if !ranked.unranked.isEmpty {
            return (AnchorContent(text: past ? PopoverCopy.allClearStaleTitle : PopoverCopy.allClearUnrankedTitle),
                    StatementContent(kind: past ? .allClearStale : .allClearUnranked,
                                   lines: [scope, PopoverCopy.unrankedLine(ranked.unranked)], buttons: []))
        }
        return (AnchorContent(text: past ? PopoverCopy.allClearStaleTitle : PopoverCopy.allClearTitle),
                StatementContent(kind: past ? .allClearStale : .allClear, lines: [scope], buttons: []))
    }

    // MARK: List

    /// "Needs you", then one section per Jira status by stage; filtered by find; the key row.
    private func baseSections() -> [ListSection] {
        guard let snapshot else {
            // While loading, key-shaped find text still offers "Open {KEY} in Jira" (§2.7.7, F21).
            guard condition == .loading, !findText.isEmpty else { return [] }
            let result = FindMatcher.result(text: findText, rows: [], projectKeys: [])
            return result.unlistedKey.map { [openKeySection($0)] } ?? []
        }

        var sections: [ListSection] = []
        if ranked.identityKnown, !ranked.needsYou.isEmpty {
            sections.append(ListSection(
                id: "needs-you", title: PopoverCopy.needsYou, count: 0, isNeedsYou: true, isDoneStage: false,
                isCollapsed: false, rows: ranked.needsYou.map { row($0, inNeedsYou: true) }
            ))
        }
        for group in ranked.stageGroups {
            sections.append(ListSection(
                id: Self.sectionID(group), title: group.statusName, count: 0, isNeedsYou: false,
                isDoneStage: group.stage.isDone, isCollapsed: false,
                rows: group.issues.map { row($0, inNeedsYou: false) }
            ))
        }

        var openKey: ListSection?
        var keyFirst = false
        if !findText.isEmpty {
            let listOrder = ranked.needsYou + ranked.stageGroups.flatMap(\.issues)
            let result = FindMatcher.result(
                text: findText, rows: listOrder, projectKeys: Set(snapshot.issues.map(\.projectKey))
            )
            let matched = Set(result.matches)
            sections = sections.compactMap { section in
                var filtered = section
                filtered.rows = section.rows.filter { $0.issueKey.map(matched.contains) == true }
                return filtered.rows.isEmpty ? nil : filtered
            }
            if let key = result.unlistedKey {
                openKey = openKeySection(key)
                keyFirst = result.unlistedKeyFirst
            }
        }

        sections = sections.map { section in
            var counted = section
            counted.count = section.rows.count
            return counted
        }
        if let openKey {
            if keyFirst { sections.insert(openKey, at: 0) } else { sections.append(openKey) }
        }
        return sections
    }

    private func openKeySection(_ key: String) -> ListSection {
        ListSection(
            id: "open-key", title: nil, count: 1, isNeedsYou: false, isDoneStage: false, isCollapsed: false,
            rows: [ListRow(
                id: .openKey(key), title: PopoverCopy.openKeyRow(key), stage: nil, showsPriorityMark: false,
                marker: nil, trailing: nil, isMovePending: false, transitions: [],
                accessibilityLabel: PopoverCopy.openKeyRowAccessibilityLabel(key)
            )]
        )
    }

    private func row(_ issue: IssueRecord, inNeedsYou: Bool) -> ListRow {
        let reasons = ranked.reasons[issue.key] ?? []
        let marker = input.markers[issue.key]
        let done = issue.stage.isDone
        let trailing: RowTrailing?
        if !findText.isEmpty {
            trailing = .key(issue.key)
        } else {
            trailing = RowDueLabel.trailing(issue.due, stage: issue.stage, today: today, locale: input.locale, calendar: input.calendar)
                .map { .due(text: $0, isAlert: inNeedsYou && RowDueLabel.isOverdue(issue.due, today: today)) }
        }
        let duePhrase: String? = {
            if inNeedsYou, let due = reasons.first(where: { !$0.isPriorityReason }) { return PopoverCopy.reason(due) }
            guard !done, issue.due != nil else { return nil }
            return RowDueLabel.phrase(issue.due, today: today, locale: input.locale, calendar: input.calendar)
        }()
        let priority = done ? nil : issue.priorityName.map { PopoverCopy.priority($0) }
        return ListRow(
            id: .issue(issue.key),
            title: issue.summary,
            stage: issue.stage,
            showsPriorityMark: !done && issue.priorityRank == .top,
            marker: marker,
            trailing: trailing,
            isMovePending: input.moves[issue.key]?.isPending == true,
            transitions: issue.transitions,
            accessibilityLabel: PopoverCopy.rowAccessibilityLabel(
                summary: issue.summary, key: issue.key, duePhrase: duePhrase, priority: priority,
                status: issue.statusName, marker: marker
            )
        )
    }

    private func cappedNotice() -> CappedNotice? {
        guard ranked.isCapped, let snapshot else { return nil }
        return CappedNotice(
            text: PopoverCopy.cappedNotice(shown: snapshot.issues.count, total: snapshot.totalMatching),
            linkTitle: PopoverCopy.openSearchResults,
            route: .searchResults
        )
    }

    // MARK: Expanded row (E1)

    private func expansion(for selection: RowID?) -> Expansion? {
        switch selection {
        case .issue(let key)?:
            return snapshot?.issues.first { $0.key == key }.map { .issue(expandedIssue($0)) }
        case .openKey(let key)?:
            return .unlistedKey(key: key, line: PopoverCopy.unlistedKeyLine)
        case .section?, nil:
            return nil
        }
    }

    private func expandedIssue(_ issue: IssueRecord) -> ExpandedIssue {
        var statusText = issue.statusName
        var trailingWord = input.markers[issue.key].map(PopoverCopy.marker)
        var inline: InlineMessage?
        let outcome = input.moves[issue.key]
        switch outcome {
        case .pending(let target)?:
            statusText = PopoverCopy.movingTo(target: target, key: issue.key)
        case .succeeded(let reported, true)?:
            trailingWord = PopoverCopy.movedTo(reported)
        case .succeededRefreshFailed?:
            statusText = PopoverCopy.movedRefreshToSee
        case .failed(let failure)?:
            let copy = PopoverCopy.moveFailure(failure, key: issue.key, site: site, kind: input.authKind)
            inline = InlineMessage(text: copy.text, detailText: copy.detail)
        case .succeeded?, nil:
            break
        }
        let awaitingRefresh = outcome?.isPending == true || outcome == .succeededRefreshFailed
        let due = RowDueLabel.phrase(issue.due, today: today, locale: input.locale, calendar: input.calendar)
        return ExpandedIssue(
            key: issue.key,
            summary: issue.summary,
            statusText: statusText,
            isMovePending: outcome?.isPending == true,
            transitions: issue.transitions,
            showsMove: !issue.transitions.isEmpty && !awaitingRefresh,
            moveEnabled: !(outcome?.disablesMove ?? false),
            trailingWord: trailingWord,
            reasonLine: "\(due) · \(PopoverCopy.priority(issue.priorityName))",
            changedLine: PopoverCopy.changedInJira(issue.updated, now: input.now, locale: input.locale, calendar: input.calendar),
            inlineMessage: inline,
            metadata: IssueMetadata(
                key: issue.key,
                assignee: issue.assignee?.displayName ?? PopoverCopy.unassigned,
                typeName: issue.typeName,
                projectName: issue.projectName
            )
        )
    }

    // MARK: Commands

    private func defaultCommand(selection: RowID?, statement: StatementContent?) -> PopoverCommand? {
        switch selection {
        case .issue(let key)?, .openKey(let key)?: .route(.issue(key: key))
        case .section(let id)?: .toggleSection(id)
        case nil: statement?.defaultButton?.command
        }
    }

    private func settingsFocus(line: StatusLine?, statement: StatementContent?) -> SettingsFocus? {
        if case .openSettings(let focus)? = line?.button { return focus }
        if case .route(.settings(let focus))? = statement?.defaultButton?.command { return focus }
        return nil
    }

    // MARK: Announcements

    private func openAnnouncement(line: StatusLine?, anchor: AnchorContent) -> String? {
        switch condition {
        case .loading:
            return PopoverCopy.loadingAnnouncement
        case .unavailable, .unconfigured:
            return anchor.text
        case .signInRejected, .queryRejected, .invalidSite, .accountNotConfirmed:
            return line?.text ?? anchor.text
        case .stale(let fetchedAt):
            return PopoverCopy.staleAnnouncement(spokenAge: spokenAge(fetchedAt))
        case .failedPastBudget(let failure, let fetchedAt):
            if failure == .offline { return PopoverCopy.offlinePastBudgetAnnouncement(spokenAge: spokenAge(fetchedAt)) }
            return line?.text
        case .failedWithinBudget, .fresh:
            if snapshot?.issues.isEmpty == true { return PopoverCopy.emptyTitle }
            if case .checking = input.sync.identity { return PopoverCopy.checkingAnnouncement }
            return nil
        }
    }

    private func countAnnouncement() -> String? {
        guard let snapshot, ranked.identityKnown, !snapshot.issues.isEmpty else { return nil }
        if !ranked.needsYou.isEmpty { return PopoverCopy.countAnnouncement(ranked.needsYou.count) }
        if ranked.isCapped { return PopoverCopy.cappedNoneAnnouncement(shown: snapshot.issues.count) }
        if !ranked.unranked.isEmpty { return PopoverCopy.allClearUnrankedTitle }
        return PopoverCopy.allClearTitle
    }
}
