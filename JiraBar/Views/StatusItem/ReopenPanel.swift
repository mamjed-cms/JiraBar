import AppKit

/// The issue window opened from Finder or Spotlight (§2.1, D10): the same content as the popover, on the
/// popover material, at the top trailing corner of the active screen. It closes like the popover.
@MainActor
final class ReopenPanel: NSPanel {
    private let hostedController: NSViewController

    init(content: NSViewController, size: NSSize) {
        hostedController = content
        super.init(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        title = PopoverCopy.windowTitle
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        isFloatingPanel = false
        // Set once the app is active (see `showAtTopTrailing`): a panel that hides on deactivate stays
        // hidden when the app launched without activation, as at a command-line launch.
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }

        let material = NSVisualEffectView()
        material.material = .popover
        material.blendingMode = .behindWindow
        material.state = .active
        let hosted = content.view
        hosted.translatesAutoresizingMaskIntoConstraints = false
        material.addSubview(hosted)
        NSLayoutConstraint.activate([
            hosted.leadingAnchor.constraint(equalTo: material.leadingAnchor),
            hosted.trailingAnchor.constraint(equalTo: material.trailingAnchor),
            hosted.topAnchor.constraint(equalTo: material.topAnchor),
            hosted.bottomAnchor.constraint(equalTo: material.bottomAnchor),
        ])
        contentView = material
        setContentSize(size)
    }

    override var canBecomeKey: Bool { true }

    /// Top trailing corner of `NSScreen.main` (the screen with the keyboard focus), inset 8 pt from the
    /// top and trailing edges of its visible frame, which excludes the menu bar, Dock and camera housing.
    func showAtTopTrailing() {
        if let visible = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame {
            let inset = DesignTokens.Layout.panelInset
            let origin = NSPoint(
                x: visible.maxX - frame.width - inset,
                y: visible.maxY - frame.height - inset
            )
            setFrameOrigin(origin)
        }
        NSApp.activate()
        makeKeyAndOrderFront(nil)
        // `orderFrontRegardless()` shows the panel even when the system has not yet made the app active.
        orderFrontRegardless()
        hidesOnDeactivate = NSApp.isActive
    }
}
