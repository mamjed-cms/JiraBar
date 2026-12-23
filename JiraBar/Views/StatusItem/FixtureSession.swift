#if DEBUG
import AppKit
import os
import SwiftUI

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "FixtureSession")

/// Fixture mode (§7.1): holds the fixture's state, its Refresh steps, its scripted move and the inert
/// routes, and drives the real status item, popover and reopen panel.
///
/// It never constructs `JiraClient`, never reads the Keychain or `CachedSecret`, never reads or writes
/// a snapshot cache, never posts a notification, and starts no timer, wake or connectivity observer
/// and no update check. Routes that would leave JiraBar or change Jira, and Settings and About, are
/// logged and do nothing.
@MainActor
@Observable
final class FixtureSession: PopoverModel, StatusItemControllerDelegate {
    let anchors = PopoverAnchors()
    /// Shown only by fixtures with an update notice; the route is inert.
    let releaseURL: URL? = URL(string: "https://github.com/mamjed-cms/JiraBar/releases")
    private(set) var summary: PopoverSummary
    private(set) var contentHeight: Double = DesignTokens.Layout.maxHeight
    /// A brief in-window notice for a route or move the prototype cannot perform; clears after 4 s.
    private(set) var notice: String?

    private var state: FixtureState
    private let scenario: FixtureScenario
    private let options: FixtureLaunchOptions
    @ObservationIgnored private var controller: StatusItemController?
    @ObservationIgnored private var selectionBeforeFind: RowID?
    @ObservationIgnored private var visibleScreenHeight = 800.0
    @ObservationIgnored private var moveTasks: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var transientTasks: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var noticeTask: Task<Void, Never>?

    init(options: FixtureLaunchOptions) {
        self.options = options
        scenario = options.fixture.scenario
        let launch = scenario.launchState()
        state = launch
        summary = scenario.summary(for: launch)
    }

    /// Takes over the status item and opens the window 0.5 s after launch.
    func start(statusItem: NSStatusItem) {
        let controller = StatusItemController(statusItem: statusItem, delegate: self)
        self.controller = controller
        controller.apply(summary.statusItem)
        logger.info("Fixture mode: \(self.scenario.name, privacy: .public)")
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            self?.openAtLaunch()
        }
    }

    /// Finder or Spotlight reopen (§2.1).
    func showReopenPanel() {
        controller?.showPanel()
    }

    private func openAtLaunch() {
        switch options.presentation {
        case .popover: controller?.showPopover()
        case .panel: controller?.showPanel()
        }
    }

    // MARK: - PopoverModel

    var findText: String {
        get { state.findText }
        set { applyFind(newValue) }
    }

    var selection: RowID? {
        get { summary.selection }
        set {
            // The selection never falls to none while rows are visible (§2.7.2).
            guard let newValue, newValue != summary.selection, summary.visibleRows.contains(newValue) else { return }
            update(announce: false) { $0.selection = newValue }
        }
    }

    func perform(_ command: PopoverCommand) {
        switch command {
        case .route(let route):
            logger.info("Fixture route, inert: \(String(describing: route), privacy: .public)")
            showNotice(unavailable: Self.noticeSubject(for: route))
        case .refresh, .tryAgain:
            refresh()
        }
    }

    func open(_ row: RowID) {
        perform(.route(.issue(key: row.key)))
    }

    func chooseTransition(_ transition: TransitionOption, forIssue key: String) {
        guard let scripted = scenario.scriptedMove else {
            logger.info("Fixture move, inert: \(key, privacy: .public) via \(transition.name, privacy: .public)")
            showNotice(unavailable: "Moving an issue")
            return
        }
        let request = FixtureMoveRequest(key: key, transition: transition)
        transientTasks[key]?.cancel()
        update(announce: false) { $0 = self.scenario.pending(request, in: $0) }
        announceMove(for: key)
        guard scripted != .staysPending else { return }
        moveTasks[key]?.cancel()
        moveTasks[key] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.finishMove(request)
        }
    }

    func showMoveMenu() {
        guard let issue = summary.selectedIssue, issue.moveEnabled, !issue.transitions.isEmpty,
              let anchor = anchors.move, let controller else { return }
        let key = issue.key
        let menu = PopoverMenus.move(issue.transitions) { [weak self] transition in
            self?.chooseTransition(transition, forIssue: key)
        }
        controller.popUp(menu, below: anchor)
    }

    func showMoreMenu() {
        guard let anchor = anchors.more, let controller else { return }
        controller.popUp(PopoverMenus.more(commands), below: anchor)
    }

    // MARK: - StatusItemControllerDelegate

    func makeWindowContent() -> NSViewController {
        let host = NSHostingController(rootView: PopoverRootView(model: self))
        host.sizingOptions = [.preferredContentSize]
        return host
    }

    func windowWillOpen(visibleScreenHeight: Double) -> NSSize {
        self.visibleScreenHeight = visibleScreenHeight
        contentHeight = PopoverLayout.height(for: summary, visibleScreenHeight: visibleScreenHeight)
        return NSSize(width: DesignTokens.Layout.width, height: contentHeight)
    }

    func windowDidOpen() {
        if let announcement = summary.openAnnouncement {
            AccessibilityNotification.Announcement(announcement).post()
        }
        for (key, outcome) in state.moves {
            if case .succeeded = outcome { clearTransient(key) }
        }
    }

    /// Find text clears, markers clear (OD4), and the next open re-anchors on the first exception (A11).
    func windowDidClose() {
        selectionBeforeFind = nil
        noticeTask?.cancel()
        notice = nil
        update(announce: false) { state in
            state.findText = ""
            state.selection = nil
            state.markers = [:]
        }
    }

    func handle(_ key: PopoverKey) -> Bool {
        switch key {
        case .down: moveSelection(by: 1)
        case .up: moveSelection(by: -1)
        case .returnKey:
            if let command = summary.defaultCommand { perform(command) }
        case .right: showMoveMenu()
        case .escape:
            guard !state.findText.isEmpty else { return false }
            applyFind("")
        case .refresh: perform(.refresh)
        case .settings: perform(.route(.settings(focus: settingsFocus)))
        case .more: showMoreMenu()
        case .help: perform(.route(.help))
        case .quit: NSApp.terminate(nil)
        }
        return true
    }

    func currentFindText() -> String { state.findText }

    func findField() -> NSSearchField? { anchors.find }

    func secondaryMenu() -> NSMenu { PopoverMenus.secondary(commands) }

    // MARK: - Inert-action notice

    /// What the inert route is called in the notice.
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
        let text = "Sample data \u{2014} \(subject) isn't available in the prototype."
        notice = text
        if controller?.isWindowShown == true { AccessibilityNotification.Announcement(text).post() }
        noticeTask?.cancel()
        noticeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.notice = nil
        }
    }

    // MARK: - State changes

    private func update(userInitiated: Bool = false, announce: Bool = true, _ change: (inout FixtureState) -> Void) {
        let before = summary
        change(&state)
        let after = scenario.summary(for: state)
        summary = after
        controller?.apply(after.statusItem)
        guard controller?.isWindowShown == true else { return }
        if before.showsList != after.showsList {
            contentHeight = PopoverLayout.height(for: after, visibleScreenHeight: visibleScreenHeight)
            controller?.resizeWindow(to: NSSize(width: DesignTokens.Layout.width, height: contentHeight))
        }
        if announce {
            for text in PopoverSummary.changeAnnouncements(from: before, to: after, userInitiated: userInitiated) {
                AccessibilityNotification.Announcement(text).post()
            }
        }
    }

    /// Refresh (⌘R, C1, Try again): advance one step; the last step repeats.
    private func refresh() {
        logger.info("Fixture refresh from step \(self.state.step + 1) of \(self.scenario.steps.count)")
        update(userInitiated: true) { $0 = self.scenario.advance($0) }
    }

    private func applyFind(_ text: String) {
        let wasEmpty = state.findText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let isEmpty = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if wasEmpty, !isEmpty { selectionBeforeFind = summary.selection }

        if isEmpty {
            update(announce: false) { state in
                state.findText = text
                state.selection = nil
            }
            let restored = FindMatcher.restoreOnClear(
                beforeFind: selectionBeforeFind?.key,
                listedKeys: summary.visibleRows.map(\.key),
                defaultSelection: SelectionPolicy.defaultSelection(needsYou: summary.ranked.needsYou.map(\.key))
            )
            selectionBeforeFind = nil
            update(announce: false) { $0.selection = restored.map(RowID.issue) }
        } else {
            update(announce: false) { state in
                state.findText = text
                state.selection = self.scenario.findSelection(in: state)
            }
            if summary.visibleRows.isEmpty, controller?.isWindowShown == true {
                AccessibilityNotification.Announcement(PopoverCopy.noMatchesAnnouncement).post()
            }
        }
    }

    private func moveSelection(by offset: Int) {
        let rows = summary.visibleRows
        guard !rows.isEmpty else { return }
        if let current = summary.selection, let index = rows.firstIndex(of: current) {
            selection = rows[min(max(index + offset, 0), rows.count - 1)]
        } else {
            selection = offset > 0 ? rows.first : rows.last
        }
    }

    private func finishMove(_ request: FixtureMoveRequest) {
        update(announce: false) { $0 = self.scenario.applyMove(request, to: $0) }
        announceMove(for: request.key)
        if case .succeeded? = state.moves[request.key] { clearTransient(request.key) }
    }

    private func announceMove(for key: String) {
        guard let outcome = state.moves[key], controller?.isWindowShown == true else { return }
        let text = PopoverCopy.moveAnnouncement(outcome, key: key, site: scenario.site, kind: scenario.authKind)
        AccessibilityNotification.Announcement(text).post()
    }

    /// "Moved to {status}" and "It's no longer in your list" show for 4 s (§3).
    private func clearTransient(_ key: String) {
        transientTasks[key]?.cancel()
        transientTasks[key] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.update(announce: false) { $0.moves[key] = nil }
        }
    }

    /// ⌘, focuses the field the current problem names, if any.
    private var settingsFocus: SettingsFocus? {
        if case .openSettings(let focus)? = summary.rail?.button { return focus }
        if case .statement(let statement) = summary.detail,
           case .route(.settings(let focus))? = statement.defaultButton?.command {
            return focus
        }
        return nil
    }

    private var commands: PopoverMenus.Commands {
        PopoverMenus.Commands(
            refresh: { [weak self] in self?.perform(.refresh) },
            openSettings: { [weak self] in self?.perform(.route(.settings(focus: self?.settingsFocus))) },
            openSearchResults: { [weak self] in self?.perform(.route(.searchResults)) },
            createIssue: { [weak self] in self?.perform(.route(.createIssue)) },
            openHelp: { [weak self] in self?.perform(.route(.help)) },
            openAbout: { [weak self] in self?.perform(.route(.about)) },
            quit: { NSApp.terminate(nil) },
            openRelease: summary.hasUpdate ? { [weak self] in
                guard let url = self?.releaseURL else { return }
                self?.perform(.route(.releasePage(url)))
            } : nil
        )
    }
}
#endif
