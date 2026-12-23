import AppKit
import SwiftUI

/// The Settings window (settings DESIGN §2.1): titled and closable only, not resizable, sized to its
/// content, position remembered. AppKit-hosted (A16) so the existing reuse logic keeps working.
///
/// Closing discards every unsaved draft (OD-Q14): `windowShouldClose` marks the model closing before
/// AppKit ends editing, so the end of editing that the close causes never saves (AT-04).
@MainActor
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    let model: SettingsModel

    init(model: SettingsModel) {
        self.model = model
        let window = SettingsWindow(
            contentRect: NSRect(x: 0, y: 0, width: SettingsView.width, height: 400),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = SettingsCopy.windowTitle
        window.isReleasedWhenClosed = false
        let hosting = NSHostingController(rootView: SettingsView(model: model))
        hosting.sizingOptions = [.preferredContentSize]
        window.contentViewController = hosting
        super.init(window: window)
        window.delegate = self
        if !window.setFrameUsingName(Self.frameName) { window.center() }
        window.setFrameAutosaveName(Self.frameName)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    static let frameName = "JiraBarSettings"

    /// ⌘W and the close button come here first; Esc never closes the window (no handler exists).
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        model.beginClosing()
        return true
    }

    func windowWillClose(_ notification: Notification) {
        model.closed()
    }

    /// Brings the window forward, focusing a field when a remedy asks for one.
    func present(focus: SettingsFocus?) {
        if let focus {
            model.requestedFocus = SettingsField(focus, instance: model.saved.instance,
                                                 queryIsAsWritten: model.workspace.filter == nil)
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

/// Ends text editing when the person clicks another control in the window, so leaving a field by a
/// click saves it as Tab does (owner override OD-Q15). Clicks in the title bar, including the close
/// button, are left alone: a close must not end editing before `windowShouldClose` (AT-04).
final class SettingsWindow: NSWindow {
    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown, let content = contentView,
           firstResponder is NSText {
            // `hitTest` takes a point in the superview's coordinates.
            let point = content.superview?.convert(event.locationInWindow, from: nil) ?? event.locationInWindow
            if let hit = content.hitTest(point), !Self.isTextInput(hit) {
                makeFirstResponder(nil)
            }
        }
        super.sendEvent(event)
    }

    private static func isTextInput(_ view: NSView) -> Bool {
        var current: NSView? = view
        while let candidate = current {
            if candidate is NSText || candidate is NSTextField { return true }
            current = candidate.superview
        }
        return false
    }
}
