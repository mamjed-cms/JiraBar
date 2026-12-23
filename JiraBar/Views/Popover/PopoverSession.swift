import AppKit
import SwiftUI

/// The source of the window's data and the routes that leave it: `IssueStore` in normal use, the
/// DEBUG `FixtureSession` for fixtures and snapshots.
@MainActor
protocol PopoverBackend: AnyObject {
    /// The sync state and Jira data; the session layers the window state on top.
    func popoverInput() -> PopoverInput
    var releaseURL: URL? { get }
    /// Performs a route. Returns `true` when it left the window (a browser or window route), which then
    /// closes with no activation hand-back (§2.1).
    func perform(_ route: Route) -> Bool
    func refresh(trigger: RefreshTrigger)
    func move(issueKey: String, transition: TransitionOption)
    func windowDidOpen()
    func windowDidClose()
}

/// The window's own state, apart from the store: selection, find, and the done-stage sections
/// expanded during this open. Reset on every open (§2.7.7, §2.7.11).
struct PopoverWindowState: Hashable, Sendable {
    var selection: RowID?
    var findText = ""
    var isFindOpen = false
    var expandedSections: Set<String> = []
}

/// Drives the issue window for one backend: the summary the views render, the selection and find
/// rules (§2.7.2, §2.7.7, §2.7.9 to §2.7.11), the keyboard map (§2.6), the menus, the status item and
/// the announcements. It owns the `StatusItemController`.
@MainActor
@Observable
final class PopoverSession: PopoverModel, StatusItemControllerDelegate {
    let anchors = PopoverAnchors()
    private(set) var summary: PopoverSummary
    private(set) var contentHeight: Double = DesignTokens.Layout.maxHeight
    private(set) var notice: String?

    @ObservationIgnored private unowned let backend: any PopoverBackend
    @ObservationIgnored private(set) var controller: StatusItemController?
    @ObservationIgnored private var window = PopoverWindowState()
    /// A fixture's launch state, applied on the first open only.
    @ObservationIgnored private var launchWindow: PopoverWindowState?
    @ObservationIgnored private var selectionBeforeFind: RowID?
    @ObservationIgnored private var visibleScreenHeight = 800.0
    @ObservationIgnored private var noticeTask: Task<Void, Never>?
    @ObservationIgnored private var tick: Timer?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init(backend: any PopoverBackend, launchWindow: PopoverWindowState? = nil) {
        self.backend = backend
        self.launchWindow = launchWindow
        summary = PopoverSummary.make(backend.popoverInput())
    }

    var releaseURL: URL? { backend.releaseURL }
    var isWindowShown: Bool { controller?.isWindowShown == true }

    /// Takes over the status item: content, click routing, the popover and the reopen panel. Starts the
    /// minute tick and the day, clock and time-zone observers (§2.7.8).
    func attach(statusItem: NSStatusItem) {
        let controller = StatusItemController(statusItem: statusItem, delegate: self)
        self.controller = controller
        recompute()
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.recompute() }
        }
        RunLoop.main.add(timer, forMode: .common)
        tick = timer
        for name in [Notification.Name.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.recompute() }
            })
        }
    }

    func showPopover() { controller?.showPopover() }
    /// Finder or Spotlight reopen (§2.1).
    func showReopenPanel() { controller?.showPanel() }

    // MARK: - Backend changes

    /// The store's data changed (a refresh, a move, markers). The selection follows §2.7.2.
    func backendDidChange(userInitiated: Bool = false) {
        let before = summary
        var next = make()
        if let selected = window.selection, !next.visibleRows.contains(selected) {
            if window.findText.isEmpty, case .issue(let key) = selected {
                let kept = SelectionPolicy.afterRefresh(
                    previous: key, oldRows: before.visibleIssueKeys, newRows: next.visibleIssueKeys,
                    defaultSelection: SelectionPolicy.defaultSelection(needsYou: next.ranked.needsYou.map(\.key))
                )
                window.selection = kept.map(RowID.issue)
            } else if !window.findText.isEmpty {
                window.selection = findSelection()
            } else {
                window.selection = nil
            }
            next = make()
        }
        apply(next, from: before, userInitiated: userInitiated)
    }

    /// Re-renders for the clock (the minute tick, a day or time-zone change) with no request.
    func recompute() {
        apply(make(), from: summary, userInitiated: false)
    }

    /// A 4 s notice in the footnote row (fixture routes and moves the prototype cannot perform).
    func showNotice(_ text: String) {
        notice = text
        if isWindowShown { AccessibilityNotification.Announcement(text).post() }
        noticeTask?.cancel()
        noticeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.notice = nil
        }
    }

    func announce(_ text: String) {
        guard isWindowShown else { return }
        AccessibilityNotification.Announcement(text).post()
    }

    private func make() -> PopoverSummary {
        var input = backend.popoverInput()
        input.selection = window.selection
        input.findText = window.findText
        input.isFindOpen = window.isFindOpen
        input.expandedSections = window.expandedSections
        return PopoverSummary.make(input)
    }

    private func apply(_ next: PopoverSummary, from before: PopoverSummary, userInitiated: Bool) {
        var next = next
        if let section = next.selectionSectionID, !window.expandedSections.contains(section) {
            window.expandedSections.insert(section)
            next = make()
        }
        summary = next
        controller?.apply(next.statusItem)
        guard isWindowShown else { return }
        if before.showsList != next.showsList {
            contentHeight = PopoverLayout.height(for: next, visibleScreenHeight: visibleScreenHeight)
            controller?.resizeWindow(to: NSSize(width: DesignTokens.Layout.width, height: contentHeight))
        }
        for text in PopoverSummary.changeAnnouncements(from: before, to: next, userInitiated: userInitiated) {
            AccessibilityNotification.Announcement(text).post()
        }
    }

    private func updateWindow(_ change: (inout PopoverWindowState) -> Void) {
        change(&window)
        apply(make(), from: summary, userInitiated: false)
    }

    // MARK: - PopoverModel

    var findText: String {
        get { window.findText }
        set { applyFind(newValue) }
    }

    var selection: RowID? {
        get { summary.selection }
        set {
            // The selection never falls to none while rows are visible (§2.7.2).
            guard let newValue, newValue != summary.selection, summary.visibleRows.contains(newValue) else { return }
            updateWindow { $0.selection = newValue }
        }
    }

    func perform(_ command: PopoverCommand) {
        switch command {
        case .route(let route): perform(route)
        case .refresh: backend.refresh(trigger: .userInitiated)
        case .tryAgain: backend.refresh(trigger: .tryAgain)
        case .toggleSection(let id): toggleSection(id)
        }
    }

    func open(_ row: RowID) {
        switch row {
        case .issue(let key), .openKey(let key): perform(.issue(key: key))
        case .section(let id): toggleSection(id)
        }
    }

    func click(_ row: RowID, count: Int) {
        switch row {
        case .section(let id):
            // A double-click on a title would toggle it twice; only the first click counts.
            guard count < 2 else { return }
            selection = row
            toggleSection(id)
        case .issue, .openKey:
            if count >= 2, let selected = summary.selection, selected.issueKey != nil {
                open(selected)
            } else {
                selection = row
            }
        }
    }

    func chooseTransition(_ transition: TransitionOption, forIssue key: String) {
        // A context-menu move selects its row first, so pending and the outcome show in E1 (F3).
        updateWindow { $0.selection = .issue(key) }
        backend.move(issueKey: key, transition: transition)
    }

    func showMoveMenu() {
        guard let issue = summary.expandedIssue, issue.showsMove, issue.moveEnabled,
              let anchor = anchors.move, let controller else { return }
        let key = issue.key
        let menu = PopoverMenus.move(issue.transitions) { [weak self] transition in
            self?.chooseTransition(transition, forIssue: key)
        }
        controller.popUp(menu, below: anchor)
    }

    func showGearMenu() {
        guard let anchor = anchors.gear, let controller else { return }
        controller.popUp(PopoverMenus.gear(commands), below: anchor)
    }

    private func perform(_ route: Route) {
        if backend.perform(route) {
            controller?.closeWindow(handBack: false)
        }
    }

    // MARK: - Find (§2.7.7, §2.7.10)

    private func openFind(seed: String) {
        guard summary.findAvailable else { return }
        if !window.isFindOpen { selectionBeforeFind = summary.selection }
        window.isFindOpen = true
        applyFind(seed)
        focusFindSoon(selectAll: false)
    }

    /// ⌘F: open find with empty text and focus it; if open, focus the field and select its text.
    private func commandF() {
        guard summary.findAvailable else { return }
        if window.isFindOpen {
            anchors.focusFind(selectAll: true)
        } else {
            openFind(seed: "")
        }
    }

    /// Esc with find open: clear its text, close it and restore the anchor and the selection.
    private func closeFind() {
        let restored = FindMatcher.restoreOnClear(
            beforeFind: selectionBeforeFind?.issueKey,
            listedKeys: closedFindIssueKeys(),
            defaultSelection: nil
        )
        selectionBeforeFind = nil
        updateWindow { state in
            state.findText = ""
            state.isFindOpen = false
            state.selection = restored.map(RowID.issue)
        }
        controller?.focusList()
    }

    private func applyFind(_ text: String) {
        let wasEmpty = window.findText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let isEmpty = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if wasEmpty, !isEmpty, selectionBeforeFind == nil { selectionBeforeFind = summary.selection }
        if isEmpty {
            // The clear button and deleting leave the empty field open; the earlier selection returns.
            let restored = FindMatcher.restoreOnClear(
                beforeFind: selectionBeforeFind?.issueKey, listedKeys: closedFindIssueKeys(), defaultSelection: nil
            )
            updateWindow { state in
                state.findText = text
                state.selection = restored.map(RowID.issue)
            }
        } else {
            window.findText = text
            window.selection = findSelection()
            let before = summary
            apply(make(), from: before, userInitiated: false)
            if summary.visibleRows.isEmpty, isWindowShown {
                AccessibilityNotification.Announcement(PopoverCopy.noMatchesAnnouncement).post()
            }
        }
    }

    /// Rules (a) to (d) of §2.7.7 for the current find text.
    private func findSelection() -> RowID? {
        let input = backend.popoverInput()
        let ranked = summary.ranked
        let rows = ranked.needsYou + ranked.stageGroups.flatMap(\.issues)
        let projectKeys = Set(input.sync.snapshot?.issues.map(\.projectKey) ?? [])
        let result = FindMatcher.result(text: window.findText, rows: rows, projectKeys: projectKeys)
        switch FindMatcher.selection(for: result) {
        case .issue(let key): return .issue(key)
        case .unlistedKey(let key): return .openKey(key)
        case .none: return nil
        }
    }

    /// The issue keys listed with find closed, collapsed sections included.
    private func closedFindIssueKeys() -> [String] {
        summary.ranked.listOrderKeys
    }

    private func focusFindSoon(selectAll: Bool) {
        Task { @MainActor [weak self] in
            for _ in 0..<10 {
                guard let self, self.window.isFindOpen else { return }
                if self.anchors.isFindFocused || self.anchors.focusFind(selectAll: selectAll) { return }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    // MARK: - Done-stage sections (§2.7.11)

    private func toggleSection(_ id: String) {
        updateWindow { state in
            if state.expandedSections.contains(id) || summary.sections.first(where: { $0.id == id })?.isCollapsed == false {
                state.expandedSections.remove(id)
                if case .issue(let key)? = state.selection, summary.doneSectionID(ofIssue: key) == id {
                    state.selection = .section(id)
                }
            } else {
                state.expandedSections.insert(id)
            }
        }
    }

    // MARK: - StatusItemControllerDelegate

    func makeWindowContent() -> NSViewController {
        let host = NSHostingController(rootView: PopoverRootView(model: self))
        host.sizingOptions = [.preferredContentSize]
        return host
    }

    /// Resets the window state (or applies a fixture's launch state once) and computes the height.
    func windowWillOpen(visibleScreenHeight: Double) -> NSSize {
        self.visibleScreenHeight = visibleScreenHeight
        window = launchWindow ?? PopoverWindowState()
        launchWindow = nil
        selectionBeforeFind = nil
        var opened = make()
        if window.selection == nil, window.findText.isEmpty, let first = opened.selection {
            window.selection = first
            opened = make()
        }
        summary = opened
        contentHeight = PopoverLayout.height(for: opened, visibleScreenHeight: visibleScreenHeight)
        return NSSize(width: DesignTokens.Layout.width, height: contentHeight)
    }

    func windowDidOpen() {
        backend.windowDidOpen()
        backendDidChange()
        if let announcement = summary.openAnnouncement {
            AccessibilityNotification.Announcement(announcement).post()
        }
    }

    /// Find text clears and find closes, done-stage sections collapse, and the next open re-anchors on
    /// the first exception (A11).
    func windowDidClose() {
        selectionBeforeFind = nil
        noticeTask?.cancel()
        notice = nil
        window = PopoverWindowState()
        backend.windowDidClose()
        recompute()
    }

    func handle(_ key: PopoverKey) -> Bool {
        switch key {
        case .down: moveSelection(by: 1)
        case .up: moveSelection(by: -1)
        case .returnKey:
            if let command = summary.defaultCommand { perform(command) }
        case .right: return right()
        case .left: return left()
        case .space:
            guard case .section(let id)? = summary.selection else { return false }
            toggleSection(id)
        case .escape:
            guard summary.isFindOpen else { return false }
            closeFind()
        case .find: commandF()
        case .refresh: perform(.refresh)
        case .settings: perform(.settings(focus: summary.settingsFocus))
        case .gear: showGearMenu()
        case .help: perform(.help)
        case .quit: NSApp.terminate(nil)
        }
        return true
    }

    func handle(_ action: TypeToFindAction) {
        switch action {
        case .openFind(let seed): openFind(seed: seed)
        case .append(let text): applyFind(window.findText + text)
        case .deleteBackward: applyFind(String(window.findText.dropLast()))
        case .pass: break
        }
    }

    var findIsOpen: Bool { summary.isFindOpen }
    var findIsAvailable: Bool { summary.findAvailable }
    func currentFindText() -> String { window.findText }
    func findIsFocused() -> Bool { anchors.isFindFocused }
    func secondaryMenu() -> NSMenu { PopoverMenus.secondary(commands) }

    /// → with an issue selected opens Move; with a collapsed done-stage title selected, expands it.
    private func right() -> Bool {
        if case .section(let id)? = summary.selection {
            if summary.sections.first(where: { $0.id == id })?.isCollapsed == true { toggleSection(id) }
            return true
        }
        showMoveMenu()
        return true
    }

    /// ← on a done-stage title or any of its rows collapses the section and selects its title.
    private func left() -> Bool {
        switch summary.selection {
        case .section(let id)?:
            if summary.sections.first(where: { $0.id == id })?.isCollapsed == false { toggleSection(id) }
        case .issue(let key)?:
            guard let id = summary.doneSectionID(ofIssue: key) else { return true }
            updateWindow { state in
                state.expandedSections.remove(id)
                state.selection = .section(id)
            }
        default:
            break
        }
        return true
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

    private var commands: PopoverMenus.Commands {
        PopoverMenus.Commands(
            refresh: { [weak self] in self?.perform(.refresh) },
            openSettings: { [weak self] in self?.perform(.settings(focus: self?.summary.settingsFocus)) },
            find: summary.findAvailable ? { [weak self] in self?.commandF() } : nil,
            openSearchResults: { [weak self] in self?.perform(.searchResults) },
            createIssue: { [weak self] in self?.perform(.createIssue) },
            openHelp: { [weak self] in self?.perform(.help) },
            openAbout: { [weak self] in self?.perform(.about) },
            quit: { NSApp.terminate(nil) },
            openRelease: summary.hasUpdate ? { [weak self] in
                guard let url = self?.releaseURL else { return }
                self?.perform(.releasePage(url))
            } : nil
        )
    }
}
