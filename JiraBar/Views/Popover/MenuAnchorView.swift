import SwiftUI

/// An invisible AppKit view behind a SwiftUI control, so an `NSMenu` can pop up from it with
/// `popUp(positioning:at:in:)` whether the control was clicked or a key was pressed.
struct MenuAnchorView: NSViewRepresentable {
    enum Slot {
        case move
        case more
    }

    let slot: Slot
    let anchors: PopoverAnchors

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        register(view)
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        register(view)
    }

    private func register(_ view: NSView) {
        switch slot {
        case .move: anchors.move = view
        case .more: anchors.more = view
        }
    }
}
