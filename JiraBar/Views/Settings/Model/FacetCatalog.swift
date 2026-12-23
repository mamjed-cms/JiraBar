import Foundation
import Observation

/// A saved filter in use that is not starred, looked up for its name (§3.2).
enum FilterLookup: Hashable, Sendable {
    case loading(id: Int)
    case loaded(id: Int, name: String)
    case failed(id: Int, failure: CheckFailure)

    var id: Int {
        switch self {
        case .loading(let id), .loaded(let id, _), .failed(let id, _): id
        }
    }
}

/// The four lists loaded from Jira (settings DESIGN §2.4, §3.4), for the window's lifetime only
/// (P12). Lists load only for a trusted configuration (`ConnectionGate`); a rate-limited list
/// reloads at its `Retry-After` time and an offline list when the network returns.
@MainActor
@Observable
final class FacetCatalog {
    private(set) var states: [FacetKind: FacetListState] = [:]
    private(set) var favourites: [JiraFilterDto] = []
    /// Chosen projects not on Cloud's first page, fetched by key so their names show.
    private(set) var chosenProjects: [FacetItem] = []
    private(set) var filterLookup: FilterLookup?
    /// Cloud project search results while the search field holds text and more than 100 exist.
    private(set) var projectSearch: (text: String, state: FacetListState)?
    /// The saved filters' loading line shows only after one second (§2.2 E7.1).
    private(set) var savedFiltersSlow = false

    @ObservationIgnored private let client: JiraClient
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var retryTasks: [FacetKind: Task<Void, Never>] = [:]
    @ObservationIgnored private var slowTask: Task<Void, Never>?
    @ObservationIgnored private var generation = 0

    init(client: JiraClient) {
        self.client = client
    }

    func state(_ kind: FacetKind) -> FacetListState {
        states[kind] ?? .notAvailable
    }

    var isCloud: Bool { client.instanceType == .cloud }

    /// Loads every list that is not loaded yet, or shows why it can't load.
    func refresh(saved: SavedSettings, gate: ConnectionGate, chosenProjectKeys: [String], savedFilterInUse: Int?) {
        if let gated = FacetListState.gated(saved: saved, gate: gate) {
            generation += 1
            for kind in FacetKind.allCases { states[kind] = gated }
            favourites = []
            filterLookup = nil
            return
        }
        for kind in FacetKind.allCases where !isSettled(kind) {
            load(kind, chosenProjectKeys: chosenProjectKeys)
        }
        lookUpFilter(savedFilterInUse)
    }

    /// The configuration changed: forget what was loaded for the old one.
    func reset(saved: SavedSettings, gate: ConnectionGate) {
        generation += 1
        states = [:]
        favourites = []
        chosenProjects = []
        filterLookup = nil
        projectSearch = nil
        if let gated = FacetListState.gated(saved: saved, gate: gate) {
            for kind in FacetKind.allCases { states[kind] = gated }
        }
    }

    /// "Try again" (A8).
    func reload(_ kind: FacetKind, chosenProjectKeys: [String]) {
        load(kind, chosenProjectKeys: chosenProjectKeys)
    }

    /// Reloads the lists that failed offline.
    func networkReturned(chosenProjectKeys: [String], savedFilterInUse: Int?) {
        for kind in FacetKind.allCases where state(kind) == .offline {
            load(kind, chosenProjectKeys: chosenProjectKeys)
        }
        if case .failed(let id, .offline)? = filterLookup { filterLookup = nil; lookUpFilter(id) }
    }

    private func isSettled(_ kind: FacetKind) -> Bool {
        switch state(kind) {
        case .loaded, .empty, .loading: true
        default: false
        }
    }

    private func load(_ kind: FacetKind, chosenProjectKeys: [String]) {
        let current = generation
        states[kind] = .loading
        switch kind {
        case .projects:
            client.getProjects { [weak self] result in
                guard let self, self.generation == current else { return }
                switch result {
                case .success(let page):
                    let items = FacetListOrder.projects(page.values)
                    self.states[.projects] = items.isEmpty ? .empty : .loaded(items, hasMore: page.isLast == false)
                    if page.isLast == false { self.fetchChosenProjects(chosenProjectKeys, among: items) }
                case .failure(let failure):
                    self.failed(.projects, failure, chosenProjectKeys: chosenProjectKeys)
                }
            }
        case .issueTypes:
            client.getIssueTypes { [weak self] result in
                guard let self, self.generation == current else { return }
                switch result {
                case .success(let dtos):
                    let items = FacetListOrder.issueTypes(dtos)
                    self.states[.issueTypes] = items.isEmpty ? .empty : .loaded(items, hasMore: false)
                case .failure(let failure):
                    self.failed(.issueTypes, failure, chosenProjectKeys: chosenProjectKeys)
                }
            }
        case .priorities:
            client.getPriorities { [weak self] result in
                guard let self, self.generation == current else { return }
                switch result {
                case .success(let dtos):
                    let items = FacetListOrder.priorities(dtos)
                    self.states[.priorities] = items.isEmpty ? .empty : .loaded(items, hasMore: false)
                case .failure(let failure):
                    self.failed(.priorities, failure, chosenProjectKeys: chosenProjectKeys)
                }
            }
        case .savedFilters:
            savedFiltersSlow = false
            slowTask?.cancel()
            slowTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self, self.state(.savedFilters) == .loading else { return }
                self.savedFiltersSlow = true
            }
            client.getFavouriteFilters { [weak self] result in
                guard let self, self.generation == current else { return }
                self.slowTask?.cancel()
                switch result {
                case .success(let dtos):
                    self.favourites = FacetListOrder.filters(dtos)
                    let items = self.favourites.map { FacetItem(value: $0.id, name: $0.name, id: $0.id) }
                    self.states[.savedFilters] = items.isEmpty ? .empty : .loaded(items, hasMore: false)
                case .failure(let failure):
                    self.failed(.savedFilters, failure, chosenProjectKeys: chosenProjectKeys)
                }
            }
        }
    }

    private func failed(_ kind: FacetKind, _ failure: CheckFailure, chosenProjectKeys: [String]) {
        let state: FacetListState = failure == .serverError(403) ? .needsSignIn : FacetListState(failure: failure)
        states[kind] = state
        if case .rateLimited(let retryAt) = state {
            retryTasks[kind]?.cancel()
            retryTasks[kind] = Task { [weak self] in
                try? await Task.sleep(for: .seconds(max(0, retryAt.timeIntervalSinceNow)))
                guard !Task.isCancelled else { return }
                self?.load(kind, chosenProjectKeys: chosenProjectKeys)
            }
        }
    }

    private func fetchChosenProjects(_ keys: [String], among items: [FacetItem]) {
        let missing = keys.filter { FacetListOrder.match($0, in: items, kind: .projects) == nil }
        guard !missing.isEmpty else { return }
        let current = generation
        client.getProjects(keys: missing) { [weak self] result in
            guard let self, self.generation == current, case .success(let page) = result else { return }
            self.chosenProjects = FacetListOrder.projects(page.values)
        }
    }

    // MARK: - Project search (Cloud, more than 100 projects)

    /// Runs a Cloud project search 300 ms after the last keystroke when the first page is not all.
    func searchProjects(_ text: String) {
        searchTask?.cancel()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isCloud, case .loaded(_, true) = state(.projects), !trimmed.isEmpty else {
            projectSearch = nil
            return
        }
        projectSearch = (trimmed, .loading)
        let current = generation
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, let self else { return }
            self.client.getProjects(query: trimmed) { [weak self] result in
                guard let self, self.generation == current, self.projectSearch?.text == trimmed else { return }
                switch result {
                case .success(let page):
                    let items = FacetListOrder.projects(page.values)
                    self.projectSearch = (trimmed, items.isEmpty ? .empty : .loaded(items, hasMore: false))
                case .failure(let failure):
                    self.projectSearch = (trimmed, FacetListState(failure: failure))
                }
            }
        }
    }

    // MARK: - A saved filter in use

    /// Looks up the name of a saved filter in use that is not starred.
    func lookUpFilter(_ id: Int?) {
        guard let id else { filterLookup = nil; return }
        if favourites.contains(where: { $0.id == String(id) }) { filterLookup = nil; return }
        if let lookup = filterLookup, lookup.id == id, !isRetryable(lookup) { return }
        filterLookup = .loading(id: id)
        let current = generation
        client.getFilter(id: id) { [weak self] result in
            guard let self, self.generation == current, self.filterLookup?.id == id else { return }
            switch result {
            case .success(let dto): self.filterLookup = .loaded(id: id, name: dto.name)
            case .failure(let failure): self.filterLookup = .failed(id: id, failure: failure)
            }
        }
    }

    func retryFilterLookup() {
        guard let lookup = filterLookup else { return }
        let id = lookup.id
        filterLookup = nil
        lookUpFilter(id)
    }

    private func isRetryable(_ lookup: FilterLookup) -> Bool {
        if case .failed = lookup { return true }
        return false
    }

    /// Names known for saved filters: the starred ones and a looked-up one.
    var savedFilterNames: [Int: String] {
        var names: [Int: String] = [:]
        for filter in favourites { if let id = Int(filter.id) { names[id] = filter.name } }
        if case .loaded(let id, let name)? = filterLookup { names[id] = name }
        return names
    }
}
