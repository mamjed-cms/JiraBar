#if DEBUG
import AppKit
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "FixtureSession")

/// Fixture mode (§7.1): the backend that holds a fixture's state, its Refresh steps, its scripted move
/// and the inert routes, behind the same `PopoverSession` and status item the real store uses.
///
/// It never constructs `JiraClient`, never reads the Keychain or `CachedSecret`, never reads or writes
/// a snapshot cache, never posts a notification, and starts no timer, wake or connectivity observer
/// and no update check. Routes that would leave JiraBar or change Jira, and Settings and About, are
/// logged, do nothing, and say so for 4 s in the footnote row.
@MainActor
final class FixtureSession: PopoverBackend {
    /// Shown only by fixtures with an update notice; the route is inert.
    let releaseURL: URL? = URL(string: "https://github.com/mamjed-cms/JiraBar/releases")

    private var state: FixtureState
    private let scenario: FixtureScenario
    private let options: FixtureLaunchOptions
    private(set) var session: PopoverSession!
    private var moveTasks: [String: Task<Void, Never>] = [:]
    private var transientTasks: [String: Task<Void, Never>] = [:]

    init(options: FixtureLaunchOptions) {
        self.options = options
        scenario = options.fixture.scenario
        state = scenario.launchState()
        session = PopoverSession(backend: self, launchWindow: PopoverWindowState(
            selection: state.selection, findText: state.findText,
            isFindOpen: !state.findText.isEmpty, expandedSections: scenario.expandedSections
        ))
    }

    /// Takes over the status item and opens the window 0.5 s after launch.
    func start(statusItem: NSStatusItem) {
        session.attach(statusItem: statusItem)
        logger.info("Fixture mode: \(self.scenario.name, privacy: .public)")
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard let self else { return }
            switch self.options.presentation {
            case .popover: self.session.showPopover()
            case .panel: self.session.showReopenPanel()
            }
        }
    }

    /// Finder or Spotlight reopen (§2.1).
    func showReopenPanel() {
        session.showReopenPanel()
    }

    // MARK: - PopoverBackend

    func popoverInput() -> PopoverInput {
        var input = scenario.input(for: state)
        input.selection = nil
        input.findText = ""
        input.isFindOpen = false
        input.expandedSections = []
        return input
    }

    func perform(_ route: Route) -> Bool {
        logger.info("Fixture route, inert: \(String(describing: route), privacy: .public)")
        showNotice(unavailable: Self.noticeSubject(for: route))
        return false
    }

    /// Refresh (⌘R, C1, Try again): advance one step; the last step repeats.
    func refresh(trigger: RefreshTrigger) {
        logger.info("Fixture refresh from step \(self.state.step + 1) of \(self.scenario.steps.count)")
        state = scenario.advance(state)
        session.backendDidChange(userInitiated: trigger.isUserInitiated)
    }

    func move(issueKey key: String, transition: TransitionOption) {
        guard let scripted = scenario.scriptedMove else {
            logger.info("Fixture move, inert: \(key, privacy: .public) via \(transition.name, privacy: .public)")
            showNotice(unavailable: "Moving an issue")
            return
        }
        let request = FixtureMoveRequest(key: key, transition: transition)
        transientTasks[key]?.cancel()
        state = scenario.pending(request, in: state)
        session.backendDidChange()
        announceMove(for: key)
        guard scripted != .staysPending else { return }
        moveTasks[key]?.cancel()
        moveTasks[key] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.finishMove(request)
        }
    }

    func windowDidOpen() {
        for (key, outcome) in state.moves {
            if case .succeeded = outcome { clearTransient(key) }
        }
    }

    /// Markers clear when the window closes (OD4).
    func windowDidClose() {
        state.markers = [:]
        state.selection = nil
        state.findText = ""
    }

    // MARK: - Moves and notices

    private func finishMove(_ request: FixtureMoveRequest) {
        state = scenario.applyMove(request, to: state)
        session.backendDidChange()
        announceMove(for: request.key)
        if case .succeeded? = state.moves[request.key] { clearTransient(request.key) }
    }

    private func announceMove(for key: String) {
        guard let outcome = state.moves[key] else { return }
        session.announce(PopoverCopy.moveAnnouncement(outcome, key: key, site: scenario.site, kind: scenario.authKind))
    }

    /// "Moved to {status}" and "It's no longer in your list" show for 4 s (§3).
    private func clearTransient(_ key: String) {
        transientTasks[key]?.cancel()
        transientTasks[key] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled, let self else { return }
            self.state.moves[key] = nil
            self.session.backendDidChange()
        }
    }

    private static func noticeSubject(for route: Route) -> String {
        switch route {
        case .issue, .searchResults, .createIssue: "Opening in Jira"
        case .settings: "Settings"
        case .help: "Help"
        case .about: "About"
        case .releasePage: "Opening the release page"
        }
    }

    /// Never a silent dead click: say the prototype cannot do this, then let the notice go after 4 s.
    private func showNotice(unavailable subject: String) {
        session.showNotice("Sample data \u{2014} \(subject) isn't available in the prototype.")
    }
}
#endif
