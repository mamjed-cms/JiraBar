import Foundation

/// One item in a list loaded from Jira (§2.4).
struct FacetItem: Hashable, Sendable, Identifiable {
    /// Project key, or the name for issue types and priorities.
    let value: String
    let name: String
    /// Project key shown trailing in secondary text; `nil` for the other lists.
    let detail: String?
    let id: String

    init(value: String, name: String, detail: String? = nil, id: String) {
        self.value = value
        self.name = name
        self.detail = detail
        self.id = id
    }
}

/// Which list (§2.4); names `{noun}` in §3.4 copy.
enum FacetKind: Hashable, Sendable, CaseIterable {
    case projects
    case issueTypes
    case priorities
    case savedFilters

    var noun: String {
        switch self {
        case .projects: "projects"
        case .issueTypes: "issue types"
        case .priorities: "priorities"
        case .savedFilters: "your saved filters"
        }
    }

    var capitalNoun: String {
        switch self {
        case .projects: "Projects"
        case .issueTypes: "Issue types"
        case .priorities: "Priorities"
        case .savedFilters: "Your saved filters"
        }
    }

    /// "Any project", "Any type", "Any priority".
    var anyLabel: String {
        switch self {
        case .projects: "Any project"
        case .issueTypes: "Any type"
        case .priorities: "Any priority"
        case .savedFilters: ""
        }
    }
}

/// A list's state (§3.4, §6 `FacetListState`).
enum FacetListState: Hashable, Sendable {
    case notAvailable
    case waitingForCheck
    case loading
    case loaded([FacetItem], hasMore: Bool)
    case failed(code: Int)
    case unreachable
    case unreadable
    case rateLimited(retryAt: Date)
    case offline
    case needsSignIn
    case empty

    var items: [FacetItem] {
        if case .loaded(let items, _) = self { return items }
        return []
    }

    /// Maps a failed request to its list state.
    init(failure: CheckFailure) {
        switch failure {
        case .offline: self = .offline
        case .unreachable: self = .unreachable
        case .serverError(let code): self = .failed(code: code)
        case .unreadable: self = .unreadable
        case .rateLimited(let retryAt): self = .rateLimited(retryAt: retryAt)
        case .signInRejected: self = .needsSignIn
        case .invalidSite: self = .notAvailable
        case .queryRejected: self = .failed(code: 400)
        }
    }

    /// The state before any request: not available without a site and sign-in, waiting while the
    /// configuration is untrusted (§2.6), or `nil` when the list may load.
    static func gated(saved: SavedSettings, gate: ConnectionGate) -> FacetListState? {
        guard case .ready = saved.configuration, saved.siteIsValid else { return .notAvailable }
        return SettingsRequestPolicy.automaticTarget(saved: saved, gate: gate) == nil ? .waitingForCheck : nil
    }

    /// True when "Try again" (A8) applies.
    var canTryAgain: Bool {
        switch self {
        case .failed, .unreachable, .unreadable: true
        default: false
        }
    }

    /// The line inside the popover, or under "Start from" for saved filters (§3.4); `nil` when the
    /// list shows instead (or, for saved filters, when nothing shows).
    func message(_ kind: FacetKind, site: String, format: SettingsFormat) -> String? {
        switch self {
        case .notAvailable: SettingsCopy.addSiteToChoose(kind.noun)
        case .waitingForCheck: SettingsCopy.loadOnceConnected(kind.capitalNoun)
        case .loading: SettingsCopy.loadingList(kind.noun)
        case .loaded: nil
        case .failed(let code): SettingsCopy.listFailed(kind.noun, site: site, code: code)
        case .unreachable: SettingsCopy.listUnreachable(kind.noun, site: site)
        case .unreadable: SettingsCopy.listUnreadable(kind.noun, site: site)
        case .rateLimited(let retryAt): SettingsCopy.slowDown(until: format.time(retryAt))
        case .offline: SettingsCopy.listOffline
        case .needsSignIn: SettingsCopy.listNeedsSignIn(kind.noun)
        case .empty:
            switch kind {
            case .projects: SettingsCopy.noProjects(site)
            case .issueTypes: SettingsCopy.noIssueTypes
            case .priorities: SettingsCopy.noPriorities
            case .savedFilters: nil
            }
        }
    }
}

/// The row button's summary (§2.2 E7.3): "Any project", one name, two names, or "{first} and {n} more".
enum FacetSummary {
    static func text(_ names: [String], kind: FacetKind) -> String {
        switch names.count {
        case 0: kind.anyLabel
        case 1: names[0]
        case 2: "\(names[0]), \(names[1])"
        default: "\(names[0]) and \(names.count - 1) more"
        }
    }
}
