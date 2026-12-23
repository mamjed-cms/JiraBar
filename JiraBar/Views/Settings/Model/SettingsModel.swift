import Foundation
import Observation
import Defaults

/// The Settings window's state (settings DESIGN §2, §6). One per open window; closing drops it and
/// every draft with it (OD-Q14). Writes go to the existing Defaults and Keychain keys only (OD-S1).
@MainActor
@Observable
final class SettingsModel {
    @ObservationIgnored let connection: ConnectionMonitor
    @ObservationIgnored let network: NetworkMonitor
    @ObservationIgnored private let client: JiraClient
    @ObservationIgnored private let cloudTokenStore = FromKeychain(.jiraToken)
    @ObservationIgnored private let serverTokenStore = FromKeychain(.jiraServerToken)
    @ObservationIgnored let format = SettingsFormat.current

    private(set) var session: SettingsSession
    private(set) var workspace: QueryWorkspace
    let catalog: FacetCatalog
    let queryCheck: QueryCheck

    private(set) var isChecking = false
    private(set) var keychainFailed = false
    private(set) var limitInvalid = false
    /// Every Jira message in the receipt, after "and {n} more" (A38).
    var showsAllMessages = false
    var advancedExpanded: Bool
    /// A field to focus: from `openSettingsWindow(focus:)`, an E3 link, or a control removing itself.
    var requestedFocus: SettingsField?
    /// The secret fields' text (the Keychain holds the saved value).
    private(set) var cloudToken: String
    private(set) var serverToken: String
    var limitText: String {
        didSet { limitChanged() }
    }

    /// `saved` defaults to the values in Defaults and the Keychain; previews pass their own.
    init(connection: ConnectionMonitor, network: NetworkMonitor = .shared, focus: SettingsFocus? = nil, saved: SavedSettings? = nil) {
        self.connection = connection
        self.network = network
        let client = JiraClient()
        self.client = client
        self.catalog = FacetCatalog(client: client)
        self.queryCheck = QueryCheck(client: client, connection: connection)
        let workspace = QueryWorkspace(stored: Defaults[.jql])
        self.workspace = workspace
        let saved = saved ?? SavedSettings.load()
        self.session = SettingsSession(saved: saved, advancedText: workspace.effectiveText)
        self.cloudToken = saved.cloudToken
        self.serverToken = saved.serverToken
        self.limitText = Defaults[.maxResults]
        // Collapsed each time Settings opens; expanded only when the query is shown as written.
        let asWritten = workspace.filter == nil
        self.advancedExpanded = asWritten
        if let focus {
            requestedFocus = SettingsField(focus, instance: saved.instance, queryIsAsWritten: asWritten)
        }
    }

    var saved: SavedSettings { session.saved }

    // MARK: - Lifecycle

    func appeared() {
        connection.isSettingsOpen = true
        refreshLists()
    }

    /// `windowShouldClose`: from here nothing saves, and the drafts are dropped (AT-04).
    func beginClosing() {
        session.beginClosing()
        queryCheck.cancel()
    }

    func closed() {
        connection.isSettingsOpen = false
    }

    /// A refresh or check succeeded, or the network returned: load what is waiting.
    func connectionChanged() {
        refreshLists()
        queryCheck.resumeIfWaiting(saved: saved, isOnline: network.isSatisfied)
    }

    func networkChanged() {
        guard network.isSatisfied else { return }
        catalog.networkReturned(chosenProjectKeys: workspace.filter?.projects ?? [], savedFilterInUse: workspace.filter?.savedFilterID)
        connectionChanged()
    }

    private func refreshLists() {
        catalog.refresh(
            saved: saved, gate: connection.gate,
            chosenProjectKeys: workspace.filter?.projects ?? [],
            savedFilterInUse: workspace.filter?.savedFilterID
        )
        workspace.savedFilterNames = catalog.savedFilterNames
    }

    func tryAgain(_ kind: FacetKind) {
        catalog.reload(kind, chosenProjectKeys: workspace.filter?.projects ?? [])
    }

    // MARK: - Status

    func summary(now: Date) -> SettingsSummary {
        let saved = self.saved
        let inputs = ConnectionInputs(
            instance: saved.instance,
            authKind: saved.authKind,
            configuration: saved.configuration,
            siteIsValid: saved.siteIsValid,
            gate: connection.gate,
            isChecking: isChecking,
            lastCheck: connection.lastCheck,
            lastQueryCheck: connection.lastQueryCheck,
            sync: connection.sync,
            effectiveQuery: workspace.effectiveText,
            now: now,
            refreshMinutes: Defaults[.refreshRate]
        )
        let syncedName = connection.sync.syncedQuery.flatMap {
            StartFromSelection(IssueFilterJQL.read($0).filter).name(savedFilterNames: catalog.savedFilterNames)
        }
        return SettingsSummary(
            inputs: inputs,
            siteHost: saved.endpoints.host,
            siteURL: saved.siteURL,
            syncedQueryName: syncedName,
            queryIsAsWritten: workspace.filter == nil && workspace.needsFilter == nil,
            format: format
        )
    }

    var receipt: QueryReceipt {
        QueryReceipt.make(workspace: workspace, saveCheck: queryCheck.state, siteHost: saved.endpoints.host, format: format)
    }

    /// What VoiceOver announces when it first appears (§5).
    var announcements: SettingsSummary.Announcements {
        let summary = summary(now: Date())
        let list: String? = {
            guard catalog.savedFiltersSlow || catalog.state(.savedFilters) != .loading else { return nil }
            return savedFiltersLine
        }()
        return SettingsSummary.Announcements(
            headline: summary.announcedHeadline,
            needsFilter: workspace.needsFilter != nil,
            limitInvalid: limitInvalid,
            keychainFailed: keychainFailed ? SettingsCopy.keychainWriteFailed(saved.authKind) : nil,
            saveCheck: QueryReceipt.checkAnnouncement(queryCheck.state),
            receipt: receipt.announcement,
            list: list
        )
    }

    // MARK: - Site and sign-in

    var instance: JiraInstanceType {
        get { saved.instance }
        set {
            guard newValue != saved.instance else { return }
            Defaults[.instanceType] = newValue
            update { $0.instance = newValue }
        }
    }

    var serverAuth: JiraServerAuthType {
        get { saved.serverAuth }
        set {
            guard newValue != saved.serverAuth else { return }
            Defaults[.serverAuthType] = newValue
            update { $0.serverAuth = newValue }
        }
    }

    func draftText(_ field: SettingsDraft.Field) -> String { session.draft.text(field) }

    func editDraft(_ field: SettingsDraft.Field, to text: String) {
        session.edit(field, to: text)
    }

    func isDraftDirty(_ field: SettingsDraft.Field) -> Bool { session.draft.isDirty(field) }

    /// Return, or focus leaving the field (owner override OD-Q15). A close that has begun saves nothing.
    func endEditing(_ field: SettingsDraft.Field, trigger: SettingsDraft.Trigger) {
        switch field {
        case .site, .jiraURL:
            guard session.endEditing(field, trigger: trigger) else { return }
            Defaults[.orgName] = saved.orgName
            Defaults[.jiraHost] = saved.jiraHost
            configurationSaved()
        case .advanced:
            guard let typed = session.commitAdvanced(trigger: trigger) else { return }
            let result = workspace.saveAdvanced(typed)
            if result != .needsFilter { session.markAdvancedSaved(workspace.effectiveText) }
            queryChanged()
        }
    }

    /// Email (Cloud) and username (Server): saved as typed, through `DebounceTextField`.
    func setLogin(_ value: String) {
        switch saved.instance {
        case .cloud:
            guard value != saved.cloudUsername else { return }
            Defaults[.jiraUsername] = value
            update { $0.cloudUsername = value }
        case .server:
            guard value != saved.serverUsername else { return }
            Defaults[.jiraServerUsername] = value
            update { $0.serverUsername = value }
        }
    }

    /// The token or password: written to the Keychain on change, as before.
    func setSecret(_ value: String) {
        switch saved.instance {
        case .cloud:
            cloudToken = value
            cloudTokenStore.wrappedValue = value
            keychainFailed = cloudTokenStore.lastWriteFailed
            if !keychainFailed { update { $0.cloudToken = value } }
        case .server:
            serverToken = value
            serverTokenStore.wrappedValue = value
            keychainFailed = serverTokenStore.lastWriteFailed
            if !keychainFailed { update { $0.serverToken = value } }
        }
    }

    var secret: String { saved.instance == .cloud ? cloudToken : serverToken }

    private func update(_ change: (inout SavedSettings) -> Void) {
        session.update(change)
        configurationSaved()
    }

    /// A saved change to the gate's key: forget lists and results for the old configuration.
    private func configurationSaved() {
        let before = connection.gate.currentKey
        connection.configurationSaved(saved.key)
        guard connection.gate.currentKey != before else { return }
        catalog.reset(saved: saved, gate: connection.gate)
        refreshLists()
    }

    // MARK: - Check connection

    /// Saves the site drafts, then runs the probe and one search with the saved values (A13).
    func checkConnection() {
        guard !isChecking else { return }
        if session.saveSiteDraftsForCheck() {
            Defaults[.orgName] = saved.orgName
            Defaults[.jiraHost] = saved.jiraHost
            configurationSaved()
        }
        let key = saved.key
        let query = workspace.effectiveText
        guard SettingsRequestPolicy.checkTarget(saved: saved) != nil else {
            if case .ready = saved.configuration {
                connection.checkFinished(CheckResult(key: key, query: query, at: Date(), outcome: .failed(.invalidSite)))
            }
            requestedFocus = firstMissingField
            return
        }
        if case .failedPastBudget(.rateLimited(let until)) = summary(now: Date()).state, until > Date() { return }
        if case .failedWithinBudget(.rateLimited(let until)) = summary(now: Date()).state, until > Date() { return }
        isChecking = true
        client.checkConnection(jql: query) { [weak self] result in
            guard let self else { return }
            self.isChecking = false
            let outcome: CheckResult.Outcome = switch result {
            case .success(let identity): .connected(identity)
            case .failure(let failure): .failed(failure)
            }
            self.connection.checkFinished(CheckResult(key: key, query: query, at: Date(), outcome: outcome))
            if case .success = result { self.connectionChanged() }
        }
    }

    /// The rate-limit wait while "Check connection" sends nothing (§3.1).
    func rateLimitAnnouncement(now: Date) -> String? {
        switch summary(now: now).state {
        case .failedPastBudget(.rateLimited(let until)), .failedWithinBudget(.rateLimited(let until)):
            until > now ? "\(SettingsCopy.rateLimited). \(SettingsCopy.tryingAgain(at: format.time(until)))." : nil
        default: nil
        }
    }

    private var firstMissingField: SettingsField? {
        guard case .missing(let missing) = saved.configuration else {
            return saved.instance == .cloud ? .site : .jiraURL
        }
        if missing.contains(.site) { return saved.instance == .cloud ? .site : .jiraURL }
        return saved.instance == .cloud && saved.cloudUsername.isEmpty ? .email : .credential
    }

    // MARK: - Builder

    var startFrom: StartFromSelection {
        get { workspace.selection }
        set {
            guard newValue != .custom, newValue != workspace.selection else { return }
            workspace.start(from: newValue)
            queryChanged()
        }
    }

    /// The builder state the facets show (the defaults when shown as written; hidden then).
    var filter: IssueFilter { workspace.filter ?? .defaults }

    func setFilter(_ change: (inout IssueFilter) -> Void) {
        var next = filter
        change(&next)
        guard next != workspace.filter else { return }
        workspace.setFacets(next)
        queryChanged()
    }

    var assignee: IssueFilter.Assignee {
        get { filter.assignee }
        set { setFilter { $0.assignee = newValue } }
    }

    var status: IssueFilter.Status {
        get { filter.status }
        set { setFilter { $0.status = newValue } }
    }

    var due: IssueFilter.Due {
        get { filter.due }
        set { setFilter { $0.due = newValue } }
    }

    var watching: Bool {
        get { filter.watching }
        set { setFilter { $0.watching = newValue } }
    }

    var reportedByMe: Bool {
        get { filter.reportedByMe }
        set { setFilter { $0.reportedByMe = newValue } }
    }

    var updatedInLast7Days: Bool {
        get { filter.updatedInLast7Days }
        set { setFilter { $0.updatedInLast7Days = newValue } }
    }

    func values(_ kind: FacetKind) -> [String] {
        switch kind {
        case .projects: filter.projects
        case .issueTypes: filter.issueTypes
        case .priorities: filter.priorities
        case .savedFilters: []
        }
    }

    /// Checks or unchecks an item; a value read from the query is matched by key, name or id and
    /// removed exactly as it was written (§2.4).
    func toggle(_ item: FacetItem, in kind: FacetKind) {
        var list = values(kind)
        if let index = list.firstIndex(where: { FacetListOrder.match($0, in: [item], kind: kind) != nil }) {
            list.remove(at: index)
        } else {
            list.append(item.value)
        }
        setValues(list, for: kind)
    }

    func removeValue(_ value: String, in kind: FacetKind) {
        setValues(values(kind).filter { $0 != value }, for: kind)
    }

    func clearValues(_ kind: FacetKind) {
        setValues([], for: kind)
    }

    private func setValues(_ values: [String], for kind: FacetKind) {
        setFilter { filter in
            switch kind {
            case .projects: filter.projects = values
            case .issueTypes: filter.issueTypes = values
            case .priorities: filter.priorities = values
            case .savedFilters: break
            }
        }
    }

    func removeSavedFilter() {
        workspace.removeSavedFilter()
        requestedFocus = .issues
        queryChanged()
    }

    func useMyOpenIssues() {
        workspace.useMyOpenIssues()
        requestedFocus = .issues
        queryChanged()
    }

    func putBack() {
        workspace.putBack()
        if workspace.history.isEmpty { requestedFocus = .issues }
        queryChanged()
    }

    func paste(_ strings: [String]) {
        let text = strings.first ?? ""
        workspace.paste(PastedSearch.read(text, site: saved.endpoints))
        if workspace.filter == nil { advancedExpanded = true }
        queryChanged()
    }

    /// Writes the stored query when it changed, then schedules the save check (§2.6).
    private func queryChanged() {
        showsAllMessages = false
        workspace.savedFilterNames = catalog.savedFilterNames
        session.reloadAdvanced(workspace.effectiveText)
        guard workspace.stored != Defaults[.jql] else { return }
        Defaults[.jql] = workspace.stored
        queryCheck.queryWritten(workspace.effectiveText, saved: saved, isOnline: network.isSatisfied)
        catalog.lookUpFilter(workspace.filter?.savedFilterID)
    }

    var editInJiraURL: URL? {
        saved.endpoints.searchResultsURL(jql: workspace.effectiveText)
    }

    // MARK: - Saved filters in "Start from"

    /// The status line under "Start from" while the starred filters can't be listed (§3.4).
    var savedFiltersLine: String? {
        let state = catalog.state(.savedFilters)
        if state == .loading && !catalog.savedFiltersSlow { return nil }
        return state.message(.savedFilters, site: saved.endpoints.host ?? "your Jira site", format: format)
    }

    // MARK: - Issue limit and refresh

    private func limitChanged() {
        if let value = ResultLimit.parse(limitText) {
            limitInvalid = false
            if Defaults[.maxResults] != String(value) { Defaults[.maxResults] = String(value) }
        } else {
            limitInvalid = true
        }
    }

    var refreshRate: Int = Defaults[.refreshRate] {
        didSet { if Defaults[.refreshRate] != refreshRate { Defaults[.refreshRate] = refreshRate } }
    }

    // MARK: - Draft bindings

    var siteDraft: String {
        get { session.draft.text(.site) }
        set { session.edit(.site, to: newValue) }
    }

    var jiraURLDraft: String {
        get { session.draft.text(.jiraURL) }
        set { session.edit(.jiraURL, to: newValue) }
    }

    var advancedDraft: String {
        get { session.draft.text(.advanced) }
        set { session.edit(.advanced, to: newValue) }
    }

    var secretText: String {
        get { secret }
        set { setSecret(newValue) }
    }
}
