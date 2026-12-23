import SwiftUI

/// Three static placeholder rows while the first fetch runs: redacted, no shimmer (A11Y-09), on the
/// rows' own columns and height.
struct PlaceholderRows: View {
    let count: Int

    var body: some View {
        ForEach(0..<count, id: \.self) { _ in
            HighlightedLine(isSelected: false, showsHover: false) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    MarkerDot(marker: nil)
                    StageSymbol(stage: .toDo)
                        .centredOnCapitals()
                        .padding(.trailing, DesignTokens.Space.s)
                    Text(PopoverCopy.loadingRowPlaceholder)
                        .font(DesignTokens.TypeRole.rowSummary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: "Today")
                        .font(DesignTokens.TypeRole.callout)
                        .padding(.leading, DesignTokens.Space.s)
                }
            }
            .redacted(reason: .placeholder)
            .accessibilityHidden(true)
        }
    }
}
