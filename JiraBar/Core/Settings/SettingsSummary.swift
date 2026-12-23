import Foundation

/// E1 to E3 and the inline lines of §3.1, built from a `ConnectionState` (§6 `SettingsSummary`).
struct StatusBlock: Hashable, Sendable {
    /// E1: `prefix` + `site` + `suffix`; `site` is the host only and may be middle-truncated (F10).
    struct Headline: Hashable, Sendable {
        var prefix: String
        var site: String?
        var suffix: String = ""

        var text: String { prefix + (site ?? "") + suffix }
    }

    struct Link: Hashable, Sendable {
        let title: String
        let field: SettingsField
    }

    /// `nil` while checking or loading (a small progress indicator shows instead).
    var symbol: String?
    var isRed: Bool
    var headline: Headline
    /// E2 (§3.1). Absent never: every state but Not set up ends with the freshness term.
    var detail: String
    var detailShowsProgress: Bool
    /// E3, in precedence order.
    var links: [Link]
    /// The full saved site URL, for the tooltip and accessibility value of `{site}`.
    var siteURL: String?
}

/// A line under a field (§3.1 inline column).
struct FieldNote: Hashable, Sendable {
    var text: String
    var isError: Bool
}

/// What Settings shows for everything but the query builder (§3.1, `SettingsSummary`).
struct SettingsSummary: Hashable, Sendable {
    let state: ConnectionState
    let inputs: ConnectionInputs
    /// The host only (`acme.atlassian.net`); `nil` when no usable site is saved.
    let siteHost: String?
    let siteURL: String?
    /// The "Start from" name the synced query reads as (a preset or saved filter), for lead (c).
    let syncedQueryName: String?
    /// The Advanced field shows the query when it is as written; "Edit query" focuses it then.
    let queryIsAsWritten: Bool
    let format: SettingsFormat

    init(
        inputs: ConnectionInputs,
        siteHost: String?,
        siteURL: String?,
        syncedQueryName: String?,
        queryIsAsWritten: Bool,
        format: SettingsFormat
    ) {
        self.inputs = inputs
        self.state = ConnectionStatus.evaluate(inputs)
        self.siteHost = siteHost
        self.siteURL = siteURL
        self.syncedQueryName = syncedQueryName
        self.queryIsAsWritten = queryIsAsWritten
        self.format = format
    }

    /// `{site}` as E1 and E2 print it.
    var site: String { SettingsCopy.middleTruncated(siteHost ?? "your Jira site") }

    private var siteField: SettingsField { inputs.instance == .cloud ? .site : .jiraURL }

    private var queryField: SettingsField { queryIsAsWritten ? .advancedQuery : .issues }

    // MARK: - Status block

    var block: StatusBlock {
        let kind = inputs.authKind
        var symbol: String?
        var headline: StatusBlock.Headline
        var lead: String?
        var includeAge = true

        switch state {
        case .checking:
            headline = .init(prefix: "Checking ", site: site, suffix: "…")
        case .loading:
            headline = .init(prefix: "Loading issues from ", site: site, suffix: "…")
        case .signInRejected(let rejection):
            symbol = PopoverSymbols.signInRejected
            headline = .init(prefix: rejection == .refused ? SettingsCopy.accessRefused : SettingsCopy.signInRejected(kind))
        case .queryRejected:
            symbol = PopoverSymbols.warning
            headline = .init(prefix: SettingsCopy.queryRejected)
        case .siteInvalid:
            symbol = PopoverSymbols.warning
            headline = .init(prefix: inputs.instance == .cloud ? SettingsCopy.cloudSiteInvalid : SettingsCopy.serverSiteInvalid)
        case .accountNotConfirmed:
            symbol = PopoverSymbols.accountNotConfirmed
            headline = .init(prefix: SettingsCopy.accountNotConfirmed)
            lead = issueLead
        case .notSetUp(let missing):
            symbol = "circle.dashed"
            headline = .init(prefix: SettingsCopy.notConnectedYet)
            lead = SettingsCopy.addMissing(missing, kind: kind)
            includeAge = false
        case .notCheckedYet:
            symbol = "circle.dashed"
            headline = .init(prefix: SettingsCopy.notCheckedYet)
            lead = SettingsCopy.checkToUse
        case .failedPastBudget(let failure), .failedWithinBudget(let failure):
            (symbol, headline, lead) = transient(failure)
        case .stale:
            symbol = PopoverSymbols.stale
            headline = .init(prefix: SettingsCopy.stale)
            lead = issueLead
        case .connected:
            symbol = "checkmark.circle"
            headline = .init(prefix: "Connected to ", site: site)
            lead = issueLead
        }

        let refreshing = inputs.sync.isRefreshing && state != .checking && includeAge
        if refreshing { lead = SettingsCopy.refreshing }
        let detail: String
        if includeAge {
            let age = inputs.sync.lastSuccessAt.map { format.age(since: $0, now: inputs.now) }
            detail = SettingsCopy.detail(lead: lead, age: age)
        } else {
            detail = lead ?? ""
        }
        return StatusBlock(
            symbol: symbol,
            isRed: state.needsAction,
            headline: headline,
            detail: detail,
            detailShowsProgress: refreshing,
            links: links,
            siteURL: siteURL
        )
    }

    private func transient(_ failure: CheckFailure) -> (String?, StatusBlock.Headline, String?) {
        switch failure {
        case .offline:
            return (PopoverSymbols.offline, .init(prefix: SettingsCopy.offline), SettingsCopy.refreshesWhenOnline)
        case .unreachable:
            return (PopoverSymbols.warning, .init(prefix: "Can't reach ", site: site), SettingsCopy.triesAgain)
        case .serverError(let code):
            return (PopoverSymbols.warning, .init(prefix: SettingsCopy.jiraHadAProblem(code)), SettingsCopy.nothingToChange)
        case .unreadable:
            return (PopoverSymbols.warning, .init(prefix: SettingsCopy.unreadable), SettingsCopy.triesAgain)
        case .rateLimited(let retryAt):
            return (PopoverSymbols.stale, .init(prefix: SettingsCopy.rateLimited), SettingsCopy.tryingAgain(at: format.time(retryAt)))
        case .signInRejected, .queryRejected, .invalidSite:
            return (PopoverSymbols.warning, .init(prefix: SettingsCopy.stale), nil)
        }
    }

    /// E2's lead in states 2d, 7 and 9 (§3.1 (a) to (e)).
    var issueLead: String? {
        let sync = inputs.sync
        guard let synced = sync.syncedQuery else { return nil }
        if synced != inputs.effectiveQuery { return SettingsCopy.changesApplyLater }
        guard let count = sync.issueCount else { return nil }
        if count == 0 {
            return syncedQueryName.map(SettingsCopy.noIssuesMatch) ?? SettingsCopy.noIssuesMatchFilters
        }
        if sync.isCapped { return SettingsCopy.showingFirst(count) }
        return SettingsCopy.issueCount(count)
    }

    /// E3: one link per problem that holds, in precedence order.
    var links: [StatusBlock.Link] {
        var result: [StatusBlock.Link] = []
        func add(_ title: String, _ field: SettingsField) {
            if !result.contains(where: { $0.title == title }) { result.append(.init(title: title, field: field)) }
        }
        let key = inputs.gate.currentKey
        if case .failed(.signInRejected)? = ConnectionStatus.latestAttempt(inputs, key: key) {
            add(SettingsCopy.editSignIn, .credential)
        }
        if ConnectionStatus.queryRejection(inputs, key: key) != nil { add(SettingsCopy.editQuery, queryField) }
        if case .siteInvalid = state { add(SettingsCopy.editSite, siteField) }
        if case .accountNotConfirmed(let serverToken) = state {
            serverToken ? add(SettingsCopy.addUsername, .username) : add(SettingsCopy.editSignIn, .credential)
        }
        if case .notSetUp(let missing) = state {
            if missing.contains(.site) { add(SettingsCopy.editSite, siteField) }
            if missing.contains(.credential) { add(SettingsCopy.editSignIn, inputs.instance == .cloud ? .email : .credential) }
        }
        switch state.transientFailure {
        case .unreachable?, .unreadable?: add(SettingsCopy.editSite, siteField)
        default: break
        }
        return result
    }

    // MARK: - Inline

    /// The line under the token or password field.
    var credentialInline: FieldNote? {
        switch state {
        case .signInRejected(.refused):
            return FieldNote(text: SettingsCopy.accessRefusedInline, isError: true)
        case .signInRejected:
            return FieldNote(text: SettingsCopy.signInRejectedInline(inputs.authKind), isError: true)
        case .accountNotConfirmed(false):
            return FieldNote(text: SettingsCopy.accountNotConfirmedInline(inputs.authKind), isError: false)
        default:
            return nil
        }
    }

    /// The line under the Server username field.
    var usernameInline: FieldNote? {
        if case .accountNotConfirmed(true) = state {
            return FieldNote(text: SettingsCopy.serverNoUsernameInline, isError: false)
        }
        return nil
    }

    /// The line under the site or Jira URL field.
    var siteInline: FieldNote? {
        switch state {
        case .siteInvalid:
            FieldNote(
                text: inputs.instance == .cloud ? SettingsCopy.cloudSiteInvalidInline : SettingsCopy.serverSiteInvalidInline,
                isError: true
            )
        case .failedPastBudget(.unreachable), .failedWithinBudget(.unreachable):
            FieldNote(text: SettingsCopy.unreachableInline, isError: false)
        default:
            nil
        }
    }

    /// The capped line under the issue limit (F12), while the synced query is the stored one.
    var cappedInline: FieldNote? {
        let sync = inputs.sync
        guard sync.isCapped, sync.syncedQuery == inputs.effectiveQuery, let count = sync.issueCount else { return nil }
        let cause = count == sync.limit ? SettingsCopy.raiseLimit : SettingsCopy.jiraSentOnly(count)
        return FieldNote(text: "\(SettingsCopy.cappedLead) \(cause)", isError: false)
    }

    /// The text beside "Check connection": only the time of the latest check (F5).
    var checkedLine: String? {
        guard let check = inputs.lastCheck else { return nil }
        return SettingsCopy.checked(at: format.time(check.at))
    }

    // MARK: - Announcements (§5, F1, SS-07)

    /// The messages VoiceOver announces when they first appear.
    struct Announcements: Hashable, Sendable {
        var headline: String?
        var needsFilter = false
        var limitInvalid = false
        var keychainFailed: String?
        var saveCheck: String?
        var receipt: String?
        var list: String?
    }

    /// The text to announce for what is new in `new`, or `nil` when nothing new appeared.
    static func announcement(from old: Announcements?, to new: Announcements) -> String? {
        var parts: [String] = []
        if let headline = new.headline, headline != old?.headline { parts.append(sentence(headline)) }
        if new.needsFilter, old?.needsFilter != true { parts.append(SettingsCopy.needsFilterAnnouncement) }
        if new.limitInvalid, old?.limitInvalid != true { parts.append(SettingsCopy.limitInvalid) }
        if let failed = new.keychainFailed, failed != old?.keychainFailed { parts.append(failed) }
        if let receipt = new.receipt, receipt != old?.receipt { parts.append(receipt) }
        if let check = new.saveCheck, check != old?.saveCheck { parts.append(check) }
        if let list = new.list, list != old?.list { parts.append(list) }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// E1 as announced: nothing while checking or loading (the result is announced instead).
    var announcedHeadline: String? {
        switch state {
        case .checking, .loading: nil
        default: block.headline.prefix + (siteHost ?? "") + block.headline.suffix
        }
    }

    private static func sentence(_ text: String) -> String {
        guard let last = text.last, !".?!…".contains(last) else { return text }
        return text + "."
    }
}
