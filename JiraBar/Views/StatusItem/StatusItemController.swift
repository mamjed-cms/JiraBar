import AppKit
import SwiftUI

/// The window's keys (§2.6) as the controller hands them to its delegate.
enum PopoverKey: Sendable {
    case down, up, returnKey, right, left, space, escape
    case find, refresh, settings, gear, help, quit
}

/// What the controller needs from the window's owner.
@MainActor
protocol StatusItemControllerDelegate: AnyObject {
    /// The hosted content, built fresh for each open.
    func makeWindowContent() -> NSViewController
    /// Called before the window shows, with the visible height of the screen it opens on.
    func windowWillOpen(visibleScreenHeight: Double) -> NSSize
    func windowDidOpen()
    func windowDidClose()
    /// Returns `false` when the key was not used (Esc with find closed closes the window).
    func handle(_ key: PopoverKey) -> Bool
    /// Type-to-find (§2.7.10).
    func handle(_ action: TypeToFindAction)
    var findIsOpen: Bool { get }
    /// `false` in the no-list states, where typing does nothing.
    var findIsAvailable: Bool { get }
    /// Whether → and ← may act: find text empty, or focus outside the find field.
    func currentFindText() -> String
    func findIsFocused() -> Bool
    func secondaryMenu() -> NSMenu
}

/// The status item, its click routing, the popover and the reopen panel, the window's keys and the
/// activation hand-back (§2.1, §2.6, D1, D10).
@MainActor
final class StatusItemController: NSObject, NSPopoverDelegate, NSWindowDelegate {
    private let statusItem: NSStatusItem
    private weak var delegate: StatusItemControllerDelegate?
    private var popover: NSPopover?
    private var panel: ReopenPanel?
    private var previousApp: NSRunningApplication?
    private var keyMonitor: Any?
    private var isTrackingMenu = false
    /// Set while one container closes to open the other, so no hand-back runs in between.
    private var isSwitching = false
    /// A transient popover closes on the mouse-down of a status item click; the mouse-up must not reopen it.
    private var popoverClosedAt: Date?
    /// Cleared by a browser or window route: that destination takes activation (§2.1).
    private var handsBackOnClose = true

    init(statusItem: NSStatusItem, delegate: StatusItemControllerDelegate) {
        self.statusItem = statusItem
        self.delegate = delegate
        super.init()
        guard let button = statusItem.button else { return }
        let mark = NSImage(named: "mark-gradient-white-jira")
        mark?.size = NSSize(width: 18, height: 18)
        mark?.isTemplate = true
        button.image = mark
        button.imagePosition = .imageLeft
        button.target = self
        button.action = #selector(statusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem.menu = nil
    }

    var isWindowShown: Bool { popover?.isShown == true || panel?.isVisible == true }

    private var windowShown: NSWindow? {
        if let panel, panel.isVisible { return panel }
        return popover?.contentViewController?.view.window
    }

    // MARK: - Status item content (§2.5a)

    func apply(_ content: StatusItemContent) {
        guard let button = statusItem.button else { return }
        let size = NSFont.menuBarFont(ofSize: 0).pointSize
        let font = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .regular)
        if content.showsExclamation {
            let symbol = NSImage(systemSymbolName: PopoverSymbols.needsAction, accessibilityDescription: nil)?
                .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: size, weight: .regular))
            let attachment = NSTextAttachment()
            attachment.image = symbol
            button.attributedTitle = NSAttributedString(attachment: attachment)
        } else if let title = content.title {
            button.attributedTitle = NSAttributedString(string: title, attributes: [.font: font])
        } else {
            button.attributedTitle = NSAttributedString(string: "")
        }
        button.appearsDisabled = content.isDimmed
        button.setAccessibilityLabel(content.accessibilityLabel)
        button.setAccessibilityHelp(content.accessibilityHelp)
    }

    // MARK: - Click routing

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showSecondaryMenu()
        } else if popover?.isShown == true {
            popover?.performClose(nil)
        } else if let closedAt = popoverClosedAt, Date.now.timeIntervalSince(closedAt) < 0.4 {
            popoverClosedAt = nil
        } else {
            showPopover()
        }
    }

    private func showSecondaryMenu() {
        guard let delegate else { return }
        statusItem.menu = delegate.secondaryMenu()
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    // MARK: - Popover

    /// Only a click anchors the popover: it proves the status item is on screen (D10).
    func showPopover() {
        guard let delegate, let button = statusItem.button else { return }
        if let panel, panel.isVisible {
            isSwitching = true
            panel.close()
            isSwitching = false
        }
        let screenHeight = Double(button.window?.screen?.visibleFrame.height ?? NSScreen.main?.visibleFrame.height ?? 800)
        let size = delegate.windowWillOpen(visibleScreenHeight: screenHeight)
        let content = delegate.makeWindowContent()
        content.preferredContentSize = size

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentViewController = content
        popover.contentSize = size
        self.popover = popover

        recordPreviousApp()
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        didOpen()
    }

    func popoverWillClose(_ notification: Notification) {
        popoverClosedAt = .now
    }

    func popoverDidClose(_ notification: Notification) {
        popover = nil
        didClose()
    }

    // MARK: - Reopen panel

    /// Finder or Spotlight reopen: always the panel, never anchored (D10).
    func showPanel() {
        guard let delegate else { return }
        if let popover, popover.isShown { popover.performClose(nil) }
        if let panel, panel.isVisible {
            panel.makeKeyAndOrderFront(nil)
            return
        }
        let size = delegate.windowWillOpen(visibleScreenHeight: Double(NSScreen.main?.visibleFrame.height ?? 800))
        let panel = ReopenPanel(content: delegate.makeWindowContent(), size: size)
        panel.delegate = self
        self.panel = panel
        recordPreviousApp()
        NSApp.activate()
        panel.showAtTopTrailing()
        didOpen()
    }

    func windowDidResignKey(_ notification: Notification) {
        guard let panel, (notification.object as? NSWindow) === panel, !isTrackingMenu else { return }
        panel.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard (notification.object as? NSWindow) === panel else { return }
        panel = nil
        didClose()
    }

    /// Closes whichever window is shown; the hand-back follows in the close callbacks, except after a
    /// browser or window route, whose destination takes activation (§2.1).
    func closeWindow(handBack: Bool = true) {
        handsBackOnClose = handBack
        if let popover, popover.isShown { popover.performClose(nil) }
        if let panel, panel.isVisible { panel.close() }
    }

    /// Resizes the open window, for example when it switches between issues and a no-list state.
    func resizeWindow(to size: NSSize) {
        if let popover, popover.isShown {
            popover.contentSize = size
        }
        if let panel, panel.isVisible {
            var frame = panel.frame
            frame.origin.y += frame.height - size.height
            frame.size = size
            panel.setFrame(frame, display: true, animate: true)
        }
    }

    // MARK: - Menus from inside the window

    /// Pops `menu` up just below `anchor`. No item is highlighted until ↓ or ↑ (A20).
    func popUp(_ menu: NSMenu, below anchor: NSView) {
        isTrackingMenu = true
        defer { isTrackingMenu = false }
        let point = NSPoint(x: 0, y: anchor.isFlipped ? anchor.bounds.maxY + 4 : anchor.bounds.minY - 4)
        menu.popUp(positioning: nil, at: point, in: anchor)
    }

    // MARK: - Open and close

    private func recordPreviousApp() {
        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost?.processIdentifier != NSRunningApplication.current.processIdentifier {
            previousApp = frontmost
        }
    }

    private func didOpen() {
        handsBackOnClose = true
        installKeyMonitor()
        delegate?.windowDidOpen()
        // Focus lands in the list (§2.6); the hosted table exists after this run loop turn.
        Task { @MainActor [weak self] in
            await Task.yield()
            self?.focusList()
        }
    }

    /// Moves keyboard focus to the list: its table when it has one, otherwise the window's content, so
    /// the find field gives up focus and every key reaches the window's key monitor (§2.6). VoiceOver
    /// starts on the selected row through the list's accessibility focus.
    func focusList() {
        guard let window = windowShown, let content = window.contentView else { return }
        if let table = Self.firstTable(in: content) {
            window.makeFirstResponder(table)
        } else if window.firstResponder !== content, !window.makeFirstResponder(content) {
            window.makeFirstResponder(nil)
        }
    }

    private static func firstTable(in view: NSView) -> NSTableView? {
        if let table = view as? NSTableView { return table }
        for subview in view.subviews {
            if let table = firstTable(in: subview) { return table }
        }
        return nil
    }

    /// Runs once the last container closes: a close that only switches containers keeps the session.
    private func didClose() {
        guard !isSwitching, !isWindowShown else { return }
        removeKeyMonitor()
        delegate?.windowDidClose()
        if handsBackOnClose { handBackActivation() } else { previousApp = nil }
        handsBackOnClose = true
    }

    /// Returns activation to the app that was frontmost before the window opened (A19).
    private func handBackActivation() {
        guard NSApp.isActive else { return }
        if let previousApp, !previousApp.isTerminated,
           previousApp.activate(from: NSRunningApplication.current, options: []) {
            self.previousApp = nil
            return
        }
        self.previousApp = nil
        let appWindowOpen = NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) && $0 !== panel }
        if !appWindowOpen {
            NSApp.hide(nil)
        }
    }

    // MARK: - Keys (§2.6)

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let press = KeyPress(event)
            let used = MainActor.assumeIsolated { self?.route(press) ?? false }
            return used ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// Returns `true` when the key was used.
    private func route(_ press: KeyPress) -> Bool {
        guard !isTrackingMenu, let delegate, let window = windowShown, press.windowNumber == window.windowNumber else { return false }
        let flags = press.flags
        let characters = press.charactersIgnoringModifiers

        if flags == [.command] {
            switch characters {
            case "r": return delegate.handle(.refresh)
            case ",": return delegate.handle(.settings)
            case "f": return delegate.handle(.find)
            case "q": return delegate.handle(.quit)
            default: return false
            }
        }
        if flags == [.command, .shift] {
            switch characters {
            case "m": return delegate.handle(.gear)
            case "?", "/": return delegate.handle(.help)
            default: return false
            }
        }

        // Type-to-find runs before the list can see a printable key (§2.7.10, A24).
        let action = TypeToFindRule.decide(
            characters: press.characters,
            charactersIgnoringModifiers: press.charactersIgnoringModifiers,
            modifiers: press.modifiers,
            isDelete: press.keyCode == 51,
            findOpen: delegate.findIsOpen,
            fieldFocused: delegate.findIsFocused(),
            menuTracking: isTrackingMenu,
            hasList: delegate.findIsAvailable
        )
        if action != .pass {
            delegate.handle(action)
            return true
        }

        guard flags.isEmpty else { return false }
        let editingWithText = delegate.findIsFocused() && !delegate.currentFindText().isEmpty
        switch press.keyCode {
        case 125: return delegate.handle(.down)
        case 126: return delegate.handle(.up)
        case 36, 76: return delegate.handle(.returnKey)
        case 124:
            // In a find field with text, → and ← move the insertion point.
            return editingWithText ? false : delegate.handle(.right)
        case 123:
            return editingWithText ? false : delegate.handle(.left)
        case 49:
            return delegate.findIsFocused() ? false : delegate.handle(.space)
        case 53:
            if !delegate.handle(.escape) { closeWindow() }
            return true
        default:
            return false
        }
    }
}

/// The parts of a key-down event the window routes on, as Sendable values.
private struct KeyPress: Sendable {
    let keyCode: UInt16
    let flags: NSEvent.ModifierFlags
    let modifiers: KeyModifiers
    /// What the key types, for type-to-find.
    let characters: String
    /// Lowercased, for key equivalents.
    let charactersIgnoringModifiers: String
    let windowNumber: Int

    init(_ event: NSEvent) {
        keyCode = event.keyCode
        flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        var modifiers: KeyModifiers = []
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.command) { modifiers.insert(.command) }
        self.modifiers = modifiers
        characters = event.characters ?? ""
        charactersIgnoringModifiers = event.charactersIgnoringModifiers?.lowercased() ?? ""
        windowNumber = event.windowNumber
    }
}
