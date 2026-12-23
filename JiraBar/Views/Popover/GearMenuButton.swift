import SwiftUI

/// C3: a borderless `gearshape` button with a 24 × 24 pt hit area that pops up the AppKit gear menu
/// (⇧⌘M opens the same menu).
struct GearMenuButton<Model: PopoverModel>: View {
    let model: Model

    var body: some View {
        Button(PopoverCopy.gear, systemImage: PopoverSymbols.gear, action: showMenu)
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .frame(width: DesignTokens.Layout.iconHitArea, height: DesignTokens.Layout.iconHitArea)
            .contentShape(.rect)
            .help(PopoverCopy.gearHelp)
            .background(MenuAnchorView(slot: .gear, anchors: model.anchors))
    }

    private func showMenu() {
        model.showGearMenu()
    }
}
