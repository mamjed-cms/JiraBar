import SwiftUI

/// E8: one 6 pt dot, centred in the 12 pt gutter, for both "New" and "Changed" (§2.3). The row's
/// accessibility label names it; the expanded row says it in words.
struct MarkerDot: View {
    let marker: ChangeMarker?

    var body: some View {
        ZStack {
            if marker != nil {
                Image(systemName: PopoverSymbols.markerDot)
                    .font(.system(size: DesignTokens.Layout.markerDot))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: DesignTokens.Layout.gutter)
        .accessibilityHidden(true)
    }
}
