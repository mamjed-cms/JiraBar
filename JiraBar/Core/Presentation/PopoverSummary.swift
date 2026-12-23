import Foundation

/// Everything `PopoverSummary` reads. The window's state lives in the model that builds this.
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
    var hasUpdate: Bool = false
    /// Fixture launch only: shows "Fixture · {state}" in the command rail.
    var fixtureName: String?
}

/// The whole window, resolved from one input: the rail by the §3 precedence, the detail, the list,
/// the status item and the announcement. Copy comes from `PopoverCopy`, so every string is testable
/// without views.
struct PopoverSummary: Hashable, Sendable {
    var condition: SyncCondition
    /// `nil` when hidden (unconfigured, unavailable without cache).
    var rail: RailContent?
    var detail: DetailContent
    var showsFind: Bool
    /// `false` for the no-list states (unconfigured, empty query, unavailable without cache).
    var showsList: Bool
    var sections: [ListSection]
    var placeholderRowCount: Int
    var cappedNotice: CappedNotice?
    var statusItem: StatusItemContent
    /// The visible selection, or `nil`.
    var selection: RowID?
    var visibleRows: [RowID]
    /// What Return does.
    var defaultCommand: PopoverCommand?
    var hasUpdate: Bool
    var fixtureLabel: String?
    /// Spoken once when the window opens in this state.
    var openAnnouncement: String?
    /// The count sentence, announced when it changes while the window is open.
    var countAnnouncement: String?
    var ranked: RankedIssues

    /// The issue the detail shows, if any.
    var selectedIssue: IssueDetail? {
        if case .issue(let detail) = detail { detail } else { nil }
    }

    // MARK: - Resolution

    static func make(_ input: PopoverInput) -> PopoverSummary {
        let sync = input.sync
        let condition = SyncCondition.resolve(sync, now: input.now, refreshMinutes: input.refreshMinutes)
        let snapshot = sync.snapshot
        let today = JiraDay(containing: input.now, in: input.calendar)
        let ranked = snapshot.map {
            NeedsYouPolicy.rank($0.issues, identityDigest: sync.identity.digest, isCapped: $0.isCapped, today: today)
        } ?? .empty

        let builder = Builder(input: input, condition: condition, ranked: ranked)
        let sections = builder.sections()
        let visibleRows = sections.flatMap { $0.rows.map(\.id) }
        let selection = builder.resolvedSelection(visibleRows: visibleRows)
        let detail = builder.detail(selection: selection, visibleRows: visibleRows)

        let noList: Bool
        switch condition {
        case .unconfigured: noList = true
        default: noList = snapshot == nil ? condition != .loading : snapshot?.issues.isEmpty == true
        }

        return PopoverSummary(
            condition: condition,
            rail: builder.rail(),
            detail: detail,
            showsFind: !noList,
            showsList: !noList,
            sections: noList ? [] : sections,
            placeholderRowCount: condition == .loading ? 3 : 0,
            cappedNotice: noList ? nil : builder.cappedNotice(),
            statusItem: StatusItemContent.make(
                condition: condition, ranked: snapshot == nil ? nil : ranked, identity: sync.identity,
                authKind: input.authKind, site: input.site, now: input.now,
                locale: input.locale, calendar: input.calendar
            ),
            selection: selection,
            visibleRows: noList ? [] : visibleRows,
            defaultCommand: defaultCommand(detail: detail, selection: selection),
            hasUpdate: input.hasUpdate,
            fixtureLabel: builder.fixtureLabel,
            openAnnouncement: builder.openAnnouncement(detail: detail),
            countAnnouncement: builder.countAnnouncement(),
            ranked: ranked
        )
    }

    /// Announcements for a change while the window is open (A11Y-08). Routine unchanged refreshes say
    /// nothing (X1); a failure inside the budget is announced only for a user-clicked Refresh.
    static func changeAnnouncements(from old: PopoverSummary, to new: PopoverSummary, userInitiated: Bool) -> [String] {
        var result: [String] = []
        if let count = new.countAnnouncement, count != old.countAnnouncement {
            result.append(count)
        }
        if new.condition != old.condition, let rail = new.rail {
            switch new.condition.precedenceLevel {
            case 1, 3, 4: result.append(rail.text)
            case 5 where userInitiated: result.append(rail.text)
            default: break
            }
        }
        if new.visibleRows.isEmpty, !old.visibleRows.isEmpty, new.showsList {
            result.append(PopoverCopy.noMatchesAnnouncement)
        }
        return result
    }

    private static func defaultCommand(detail: DetailContent, selection: RowID?) -> PopoverCommand? {
        switch (selection, detail) {
        case (.issue(let key)?, _), (.openKey(let key)?, _):
            return .route(.issue(key: key))
        case (nil, .statement(let statement)):
            return statement.defaultButton?.command
        default:
            return nil
        }
    }
}

// MARK: - Builder

private struct Builder {
    let input: PopoverInput
    let condition: SyncCondition
    let ranked: RankedIssues

    private var snapshot: IssueSnapshot? { input.sync.snapshot }
    private var site: String { input.site }
    private var findText: String { input.findText.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var shownCount: Int { snapshot?.issues.count ?? 0 }

    private func age(_ date: Date) -> String {
        PopoverCopy.age(since: date, now: input.now, locale: input.locale, calendar: input.calendar)
    }

    private func spokenAge(_ date: Date) -> String {
        PopoverCopy.spokenAge(since: date, now: input.now, locale: input.locale, calendar: input.calendar)
    }

    var fixtureLabel: String? {
        #if DEBUG
        input.fixtureName.map(PopoverCopy.fixtureLabel)
        #else
        nil
        #endif
    }

    // MARK: Rail

    func rail() -> RailContent? {
        let refreshing = input.sync.isRefreshing
        func attention(_ text: String, symbol: String, button: RailButton, detail: String? = nil) -> RailContent {
            RailContent(text: text, detailText: detail, symbol: symbol, emphasis: .attention, button: refreshing ? .progress : button)
        }
        func quiet(_ text: String, button: RailButton = .refreshIcon) -> RailContent {
            RailContent(text: text, detailText: nil, symbol: nil, emphasis: .quiet, button: refreshing ? .progress : button)
        }

        switch condition {
        case .unconfigured, .unavailable:
            return nil
        case .signInRejected, .queryRejected, .invalidSite, .accountNotConfirmed:
            // Without cache the detail carries the condition and the rail hides.
            guard snapshot != nil else { return nil }
            switch condition {
            case .signInRejected(let rejection):
                return attention(PopoverCopy.railSignInRejected(rejection, kind: input.authKind),
                                 symbol: PopoverSymbols.signInRejected, button: .openSettings(.credential))
            case .queryRejected(let message):
                return attention(PopoverCopy.railQueryRejected, symbol: PopoverSymbols.warning,
                                 button: .openSettings(.query), detail: message)
            case .invalidSite:
                return attention(PopoverCopy.railInvalidSite, symbol: PopoverSymbols.warning, button: .openSettings(.site))
            case .accountNotConfirmed(let reason):
                let focus: SettingsFocus = reason == .serverDoesNotReport ? .username : .credential
                return attention(PopoverCopy.railAccountNotConfirmed, symbol: PopoverSymbols.accountNotConfirmed,
                                 button: .openSettings(focus))
            default:
                return nil
            }
        case .loading:
            return RailContent(text: PopoverCopy.railLoading(site: site), detailText: nil, symbol: nil,
                               emphasis: .quiet, button: .progress)
        case .failedPastBudget(let failure, let fetchedAt):
            let symbol = failure == .offline ? PopoverSymbols.offline : PopoverSymbols.warning
            return attention(PopoverCopy.railFailedPastBudget(failure, site: site, age: age(fetchedAt)),
                             symbol: symbol, button: .refreshLabelled)
        case .stale(let fetchedAt):
            return attention(PopoverCopy.railStale(age: age(fetchedAt)), symbol: PopoverSymbols.stale, button: .refreshLabelled)
        case .failedWithinBudget(let failure, let fetchedAt):
            if let notice = moveNotice(allowRefreshFailed: true) { return notice }
            return quiet(PopoverCopy.railFailedWithinBudget(failure, site: site, age: age(fetchedAt)))
        case .fresh(let fetchedAt):
            if let notice = moveNotice(allowRefreshFailed: false) { return notice }
            if refreshing { return quiet(PopoverCopy.railUpdating) }
            return quiet(PopoverCopy.railUpdated(age: age(fetchedAt), cappedShown: ranked.isCapped ? shownCount : nil))
        }
    }

    /// A transient move outcome replaces the rail line of (5) and (6) only (§3).
    private func moveNotice(allowRefreshFailed: Bool) -> RailContent? {
        let listed = Set(snapshot?.issues.map(\.key) ?? [])
        for (key, outcome) in input.moves.sorted(by: { $0.key < $1.key }) {
            if case .succeeded(_, false) = outcome, !listed.contains(key) {
                return RailContent(text: PopoverCopy.railMovedLeftList(key), detailText: nil, symbol: nil,
                                   emphasis: .quiet, button: .none)
            }
        }
        guard allowRefreshFailed else { return nil }
        for (key, outcome) in input.moves.sorted(by: { $0.key < $1.key }) where outcome == .succeededRefreshFailed {
            return RailContent(text: PopoverCopy.railMovedRefreshFailed(key), detailText: nil, symbol: nil,
                               emphasis: .quiet, button: input.sync.isRefreshing ? .progress : .refreshLabelled)
        }
        return nil
    }

    // MARK: List

    func sections() -> [ListSection] {
        guard let snapshot else {
            // While loading, key-shaped find text still offers "Open {KEY} in Jira" (§2.7.7, F21).
            guard condition == .loading, !findText.isEmpty else { return [] }
            let result = FindMatcher.result(text: findText, rows: [], projectKeys: [])
            return result.unlistedKey.map { [openKeySection($0)] } ?? []
        }

        var sections: [ListSection] = []
        if ranked.identityKnown, !ranked.needsYou.isEmpty {
            sections.append(ListSection(
                id: "needs-you", title: PopoverCopy.needsYou, count: nil, stage: nil, isNeedsYou: true,
                rows: ranked.needsYou.map { row($0, inNeedsYou: true) }
            ))
        }
        for group in ranked.stageGroups {
            sections.append(ListSection(
                id: "status:\(group.statusName)", title: group.statusName, count: nil, stage: group.stage,
                isNeedsYou: false, rows: group.issues.map { row($0, inNeedsYou: false) }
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
                filtered.rows = section.rows.filter { matched.contains($0.key) }
                return filtered.rows.isEmpty ? nil : filtered
            }
            if let key = result.unlistedKey {
                openKey = openKeySection(key)
                keyFirst = result.unlistedKeyFirst
            }
        }

        sections = sections.map { section in
            var counted = section
            if section.isNeedsYou {
                counted.count = PopoverCopy.needsYouCount(
                    section.rows.count,
                    cappedShown: ranked.isCapped ? shownCount : nil,
                    total: ranked.isCapped ? snapshot.totalMatching : nil
                )
            } else {
                counted.count = "\(section.rows.count)"
            }
            return counted
        }

        if let openKey {
            if keyFirst { sections.insert(openKey, at: 0) } else { sections.append(openKey) }
        }
        return sections
    }

    private func openKeySection(_ key: String) -> ListSection {
        ListSection(
            id: "open-key", title: nil, count: nil, stage: nil, isNeedsYou: false,
            rows: [ListRow(
                id: .openKey(key), title: PopoverCopy.openKeyRow(key), key: key, stage: nil,
                reasonLabel: nil, reasonSymbol: nil, reasonSymbolIsAlert: false, marker: nil,
                isMovePending: false, transitions: [],
                accessibilityLabel: PopoverCopy.openKeyRowAccessibilityLabel(key), accessibilityValue: nil
            )]
        )
    }

    private func row(_ issue: IssueRecord, inNeedsYou: Bool) -> ListRow {
        let reasons = ranked.reasons[issue.key] ?? []
        let strongest = reasons.first
        let marker = input.markers[issue.key]
        return ListRow(
            id: .issue(issue.key),
            title: issue.summary,
            key: issue.key,
            stage: issue.stage,
            reasonLabel: strongest.map(PopoverCopy.rowReason),
            reasonSymbol: inNeedsYou ? strongest.map(PopoverSymbols.reason) : nil,
            reasonSymbolIsAlert: inNeedsYou && isOverdue(strongest),
            marker: marker,
            isMovePending: input.moves[issue.key]?.isPending == true,
            transitions: issue.transitions,
            accessibilityLabel: PopoverCopy.rowAccessibilityLabel(
                key: issue.key, summary: issue.summary, status: issue.statusName, marker: marker
            ),
            accessibilityValue: reasons.isEmpty ? nil : reasons.map(PopoverCopy.reason).joined(separator: ", ")
        )
    }

    private func isOverdue(_ reason: NeedsYouReason?) -> Bool {
        if case .overdue? = reason { true } else { false }
    }

    func cappedNotice() -> CappedNotice? {
        guard ranked.isCapped, let snapshot else { return nil }
        return CappedNotice(
            text: PopoverCopy.cappedNotice(shown: snapshot.issues.count, total: snapshot.totalMatching),
            linkTitle: PopoverCopy.openSearchResults,
            route: .searchResults
        )
    }

    // MARK: Selection

    /// The detail only ever shows a visible row. With nothing selected and no find text, an issue that
    /// needs you is never hidden behind an all-clear (A11).
    func resolvedSelection(visibleRows: [RowID]) -> RowID? {
        if let selection = input.selection, visibleRows.contains(selection) { return selection }
        if input.selection == nil, findText.isEmpty, let first = ranked.needsYou.first {
            return .issue(first.key)
        }
        return nil
    }

    // MARK: Detail

    func detail(selection: RowID?, visibleRows: [RowID]) -> DetailContent {
        if case .unconfigured(let missing) = condition {
            return .statement(unconfigured(missing))
        }
        guard let snapshot else { return detailWithoutSnapshot(selection: selection) }
        if snapshot.issues.isEmpty {
            return .statement(DetailStatement(
                kind: .emptyQuery, title: PopoverCopy.emptyTitle, lines: [PopoverCopy.emptyLine],
                buttons: [settingsButton(.query, prominent: true)]
            ))
        }
        switch selection {
        case .issue(let key)?:
            if let issue = snapshot.issues.first(where: { $0.key == key }) {
                return .issue(issueDetail(issue))
            }
        case .openKey(let key)?:
            return .statement(unlistedKey(key))
        case nil:
            break
        }
        if !findText.isEmpty {
            return .statement(DetailStatement(
                kind: .findNoMatch, title: PopoverCopy.noMatchTitle, lines: [PopoverCopy.noMatchLine(findText)], buttons: []
            ))
        }
        switch input.sync.identity {
        case .notConfirmed(let reason):
            return .statement(notConfirmed(reason))
        case .checking:
            return .statement(DetailStatement(
                kind: .identityChecking, title: PopoverCopy.checkingTitle, lines: [PopoverCopy.checkingLine],
                buttons: [CommandButton(title: PopoverCopy.tryAgain, command: .tryAgain, isProminent: true)]
            ))
        case .known:
            return .statement(allClear())
        }
    }

    private func detailWithoutSnapshot(selection: RowID?) -> DetailContent {
        switch condition {
        case .loading:
            if case .openKey(let key)? = selection { return .statement(unlistedKey(key)) }
            if !findText.isEmpty {
                return .statement(DetailStatement(
                    kind: .findStillLoading, title: PopoverCopy.stillLoadingTitle,
                    lines: [PopoverCopy.stillLoadingLine], buttons: []
                ))
            }
            return .placeholder
        case .unavailable(let failure):
            return .statement(unavailable(failure))
        case .signInRejected(let rejection):
            return .statement(unavailable(.signInRejected(rejection)))
        case .queryRejected(let message):
            return .statement(unavailable(.queryRejected(message: message)))
        case .invalidSite:
            return .statement(unavailable(.invalidConfiguration))
        case .accountNotConfirmed(let reason):
            return .statement(notConfirmed(reason))
        default:
            return .placeholder
        }
    }

    private func settingsButton(_ focus: SettingsFocus?, prominent: Bool) -> CommandButton {
        CommandButton(title: PopoverCopy.openSettings, command: .route(.settings(focus: focus)), isProminent: prominent)
    }

    private var tryAgainButton: CommandButton {
        CommandButton(title: PopoverCopy.tryAgain, command: .tryAgain, isProminent: true)
    }

    private func unconfigured(_ missing: [MissingPart]) -> DetailStatement {
        let focus: SettingsFocus? = switch missing.first {
        case .site?: .site
        case .credential?: .credential
        case nil: nil
        }
        return DetailStatement(
            kind: .unconfigured, title: PopoverCopy.unconfiguredTitle,
            lines: [PopoverCopy.unconfiguredLine(missing, kind: input.authKind)],
            buttons: [settingsButton(focus, prominent: true)]
        )
    }

    private func unavailable(_ failure: SyncFailure) -> DetailStatement {
        switch failure {
        case .offline:
            DetailStatement(kind: .unavailable, title: PopoverCopy.offlineTitle, lines: [PopoverCopy.offlineLine],
                            buttons: [tryAgainButton])
        case .hostUnreachable:
            DetailStatement(kind: .unavailable, title: PopoverCopy.unreachableTitle(site: site),
                            lines: [PopoverCopy.unreachableLine],
                            buttons: [tryAgainButton, settingsButton(.site, prominent: false)])
        case .server(let code):
            DetailStatement(kind: .unavailable, title: PopoverCopy.serverErrorTitle(code: code),
                            lines: [PopoverCopy.tryLaterLine], buttons: [tryAgainButton])
        case .unreadable:
            DetailStatement(kind: .unavailable, title: PopoverCopy.unreadableTitle,
                            lines: [PopoverCopy.tryLaterLine], buttons: [tryAgainButton])
        case .rateLimited:
            DetailStatement(kind: .unavailable, title: PopoverCopy.failureCause(failure, site: site),
                            lines: [PopoverCopy.tryLaterLine], buttons: [tryAgainButton])
        case .signInRejected(let rejection):
            DetailStatement(
                kind: .unavailable,
                title: rejection == .refused ? PopoverCopy.refusedTitle : PopoverCopy.signInRejectedTitle(kind: input.authKind),
                lines: [PopoverCopy.checkSignInLine], buttons: [settingsButton(.credential, prominent: true)]
            )
        case .queryRejected(let message):
            DetailStatement(kind: .unavailable, title: PopoverCopy.queryRejectedTitle,
                            lines: message.map { [$0] } ?? [], buttons: [settingsButton(.query, prominent: true)])
        case .invalidConfiguration:
            DetailStatement(kind: .unavailable, title: PopoverCopy.invalidSiteTitle,
                            lines: [PopoverCopy.invalidSiteLine], buttons: [settingsButton(.site, prominent: true)])
        }
    }

    private func notConfirmed(_ reason: NotConfirmedReason) -> DetailStatement {
        let serverToken = reason == .serverDoesNotReport
        return DetailStatement(
            kind: .accountNotConfirmed, title: PopoverCopy.notConfirmedTitle,
            lines: [serverToken ? PopoverCopy.notConfirmedServerTokenLine : PopoverCopy.notConfirmedLine],
            buttons: [
                settingsButton(serverToken ? .username : .credential, prominent: true),
                CommandButton(title: PopoverCopy.tryAgain, command: .tryAgain, isProminent: false),
            ]
        )
    }

    private func unlistedKey(_ key: String) -> DetailStatement {
        DetailStatement(
            kind: .unlistedKey, title: key, lines: [PopoverCopy.unlistedKeyLine],
            buttons: [CommandButton(title: PopoverCopy.openInJira, command: .route(.issue(key: key)), isProminent: true)]
        )
    }

    private func allClear() -> DetailStatement {
        let past = condition.isPastBudget
        let scheme = ranked.scheme
        if ranked.isCapped {
            var lines = [PopoverCopy.cappedScope(shown: shownCount, scheme: scheme, pastTense: past)]
            if !ranked.unranked.isEmpty { lines.append(PopoverCopy.unrankedLine(ranked.unranked)) }
            return DetailStatement(
                kind: past ? .allClearStale : .allClearCapped,
                title: past ? PopoverCopy.allClearStaleTitle : PopoverCopy.allClearCappedTitle,
                lines: lines, buttons: []
            )
        }
        let scope = PopoverCopy.allClearScope(count: shownCount, scheme: scheme, pastTense: past)
        if !ranked.unranked.isEmpty {
            return DetailStatement(
                kind: past ? .allClearStale : .allClearUnranked,
                title: past ? PopoverCopy.allClearStaleTitle : PopoverCopy.allClearUnrankedTitle,
                lines: [scope, PopoverCopy.unrankedLine(ranked.unranked)], buttons: []
            )
        }
        return DetailStatement(
            kind: past ? .allClearStale : .allClear,
            title: past ? PopoverCopy.allClearStaleTitle : PopoverCopy.allClearTitle,
            lines: [scope, PopoverCopy.selectAnIssue], buttons: []
        )
    }

    private func issueDetail(_ issue: IssueRecord) -> IssueDetail {
        let reasons = ranked.reasons[issue.key] ?? []
        let needsYou = ranked.needsYouKeys.contains(issue.key)
        let marker = input.markers[issue.key].map(PopoverCopy.marker)

        var reasonParts = needsYou ? reasons.map(PopoverCopy.reason) : []
        if let marker { reasonParts.append(marker) }
        let reasonLine = reasonParts.isEmpty ? nil : reasonParts.joined(separator: " · ")

        var facts: [String] = []
        if !needsYou, !reasons.isEmpty {
            facts.append(contentsOf: reasons.map(PopoverCopy.reason))
            facts.append(PopoverCopy.assignedTo(issue.assignee))
        }
        facts.append(PopoverCopy.due(issue.due, locale: input.locale, calendar: input.calendar))
        if !reasons.contains(where: \.isPriorityReason) {
            facts.append(PopoverCopy.priority(issue.priorityName))
        }
        facts.append(PopoverCopy.changedInJira(issue.updated, now: input.now, locale: input.locale, calendar: input.calendar))

        var statusText = issue.statusName
        var footnote: String?
        var inline: InlineMessage?
        let outcome = input.moves[issue.key]
        switch outcome {
        case .pending(let target)?:
            statusText = PopoverCopy.movingTo(target: target, key: issue.key)
        case .succeeded(let reported, true)?:
            footnote = PopoverCopy.movedTo(reported)
        case .succeededRefreshFailed?:
            statusText = PopoverCopy.movedRefreshToSee
        case .failed(let failure)?:
            let copy = PopoverCopy.moveFailure(failure, key: issue.key, site: site, kind: input.authKind)
            let button: CommandButton? = failure == .signInRejected
                ? settingsButton(.credential, prominent: false) : nil
            inline = InlineMessage(text: copy.text, detailText: copy.detail, button: button)
        case .succeeded?, nil:
            break
        }

        return IssueDetail(
            key: issue.key,
            summary: issue.summary,
            reasonLine: reasonLine,
            reasonSymbol: needsYou ? reasons.first.map(PopoverSymbols.reason) : nil,
            reasonSymbolIsAlert: needsYou && isOverdue(reasons.first),
            stage: issue.stage,
            statusText: statusText,
            isMovePending: outcome?.isPending == true,
            transitions: issue.transitions,
            moveEnabled: !(outcome?.disablesMove ?? false),
            moveFootnote: footnote,
            inlineMessage: inline,
            factsLine: facts.joined(separator: " · "),
            metadata: IssueMetadata(
                key: issue.key,
                assignee: issue.assignee?.displayName ?? PopoverCopy.unassigned,
                typeName: issue.typeName,
                projectName: issue.projectName
            )
        )
    }

    // MARK: Announcements

    func openAnnouncement(detail: DetailContent) -> String? {
        switch condition {
        case .loading:
            return PopoverCopy.loadingAnnouncement
        case .unavailable, .unconfigured:
            if case .statement(let statement) = detail { return statement.title }
            return nil
        case .signInRejected, .queryRejected, .invalidSite, .accountNotConfirmed:
            if let rail = rail() { return rail.text }
            if case .statement(let statement) = detail { return statement.title }
            return nil
        case .stale(let fetchedAt):
            return PopoverCopy.staleAnnouncement(spokenAge: spokenAge(fetchedAt))
        case .failedPastBudget(let failure, let fetchedAt):
            if failure == .offline { return PopoverCopy.offlinePastBudgetAnnouncement(spokenAge: spokenAge(fetchedAt)) }
            return rail()?.text
        case .failedWithinBudget, .fresh:
            if snapshot?.issues.isEmpty == true { return PopoverCopy.emptyTitle }
            if case .checking = input.sync.identity { return PopoverCopy.checkingAnnouncement }
            return nil
        }
    }

    func countAnnouncement() -> String? {
        guard let snapshot, ranked.identityKnown, !snapshot.issues.isEmpty else { return nil }
        if !ranked.needsYou.isEmpty { return PopoverCopy.countAnnouncement(ranked.needsYou.count) }
        if ranked.isCapped { return PopoverCopy.cappedNoneAnnouncement(shown: snapshot.issues.count) }
        if !ranked.unranked.isEmpty { return PopoverCopy.allClearUnrankedTitle }
        return PopoverCopy.allClearTitle
    }
}
