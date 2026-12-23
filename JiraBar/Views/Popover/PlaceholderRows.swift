import SwiftUI

/// Three static placeholder rows while the first fetch runs: redacted, no shimmer (A11Y-09).
struct PlaceholderRows: View {
    let count: Int

    var body: some View {
        ForEach(0..<count, id: \.self) { _ in
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                MarkerDot(marker: nil)
                StageSymbol(stage: .toDo)
                    .padding(.trailing, DesignTokens.Space.s)
                Text(PopoverCopy.loadingRowPlaceholder)
                    .font(DesignTokens.TypeRole.rowSummary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "Today")
                    .font(DesignTokens.TypeRole.callout)
                    .padding(.leading, DesignTokens.Space.s)
            }
            .frame(minHeight: DesignTokens.Layout.rowMin)
            .redacted(reason: .placeholder)
            .accessibilityHidden(true)
            .selectionDisabled()
            .listRowSeparator(.hidden)
            .listRowInsets(PopoverListInsets.row)
        }
    }
}
