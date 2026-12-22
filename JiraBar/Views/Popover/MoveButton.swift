import SwiftUI

/// E7 "Move to…": a bordered button that pops up an AppKit menu of Jira's transitions, in Jira's order.
struct MoveButton<Model: PopoverModel>: View {
    let model: Model
    let isEnabled: Bool

    var body: some View {
        Button(PopoverCopy.moveButton, action: showMenu)
            .buttonStyle(.bordered)
            .disabled(!isEnabled)
            .help(PopoverCopy.moveHelp)
            .accessibilityHint(PopoverCopy.moveHelp)
            .background(MenuAnchorView(slot: .move, anchors: model.anchors))
    }

    private func showMenu() {
        model.showMoveMenu()
    }
}
