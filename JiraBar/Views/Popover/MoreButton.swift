import SwiftUI

/// C3 "More": a borderless icon button that pops up an AppKit menu (⇧⌘M opens the same menu).
struct MoreButton<Model: PopoverModel>: View {
    let model: Model

    var body: some View {
        Button(PopoverCopy.more, systemImage: PopoverSymbols.more, action: showMenu)
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .frame(width: DesignTokens.Layout.iconHitArea, height: DesignTokens.Layout.iconHitArea)
            .contentShape(.rect)
            .help(PopoverCopy.moreHelp)
            .background(MenuAnchorView(slot: .more, anchors: model.anchors))
    }

    private func showMenu() {
        model.showMoreMenu()
    }
}
