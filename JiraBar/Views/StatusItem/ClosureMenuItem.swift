import AppKit

/// An `NSMenuItem` that runs a closure, so menus built for the window need no selector targets.
@MainActor
final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(
        _ title: String,
        keyEquivalent: String = "",
        modifiers: NSEvent.ModifierFlags = [.command],
        handler: @escaping () -> Void
    ) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: keyEquivalent)
        target = self
        if !keyEquivalent.isEmpty {
            keyEquivalentModifierMask = modifiers
        }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("ClosureMenuItem is not created from a nib")
    }

    @objc private func run() {
        handler()
    }
}
