import SwiftUI

/// Static placeholder rows while the first fetch runs: redacted, no shimmer (A11Y-09).
struct PlaceholderRows: View {
    let count: Int

    var body: some View {
        ForEach(0..<count, id: \.self) { _ in
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
                StageSymbol(stage: .toDo)
                Text(PopoverCopy.loadingRowPlaceholder)
                    .font(DesignTokens.TypeRole.rowSummary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "ABC-000")
                    .font(DesignTokens.TypeRole.key)
            }
            .frame(minHeight: DesignTokens.Layout.rowMin)
            .redacted(reason: .placeholder)
            .accessibilityHidden(true)
            .selectionDisabled()
            .listRowInsets(EdgeInsets(top: 2, leading: DesignTokens.Space.m, bottom: 2, trailing: DesignTokens.Space.m))
        }
    }
}
