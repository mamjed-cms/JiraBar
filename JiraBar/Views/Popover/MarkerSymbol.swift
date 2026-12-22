import SwiftUI

/// "New" (`plus.circle`) or "Changed" (a small dot that reads as state, not as an edit control). Rows only.
struct MarkerSymbol: View {
    let marker: ChangeMarker

    var body: some View {
        Image(systemName: PopoverSymbols.marker(marker))
            .font(.system(size: marker == .changed ? DesignTokens.Layout.markerChangedGlyph : DesignTokens.Layout.markerSlot))
            .foregroundStyle(.secondary)
            .frame(width: DesignTokens.Layout.markerSlot, height: DesignTokens.Layout.markerSlot)
            .accessibilityLabel(PopoverCopy.marker(marker))
    }
}
