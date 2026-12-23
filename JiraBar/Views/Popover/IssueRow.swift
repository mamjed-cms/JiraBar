import SwiftUI

/// A collapsed row (§2.2 order 5): one line, first-baseline aligned. Gutter dot, stage symbol, the
/// priority mark in the summary's run, the summary, then the trailing due (or the key in find
/// results). Selected, the summary turns semibold and may take a second line (OD-V1); the system
/// selection carries the text colour, so the row never draws red on the highlight.
struct IssueRow: View {
    let row: ListRow
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            MarkerDot(marker: row.marker)
            StageSymbol(stage: row.stage, isPending: row.isMovePending)
                .padding(.trailing, DesignTokens.Space.s)
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
                if row.showsPriorityMark {
                    PriorityMark()
                }
                Text(row.title)
                    .font(isSelected ? DesignTokens.TypeRole.expandedSummary : DesignTokens.TypeRole.rowSummary)
                    .lineLimit(isSelected ? DesignTokens.Layout.expandedSummaryLines : 1)
                    .truncationMode(.tail)
            }
            .frame(minWidth: DesignTokens.Layout.rowSummaryMin, maxWidth: .infinity, alignment: .leading)
            if let trailing = row.trailing {
                trailingView(trailing)
                    .padding(.leading, DesignTokens.Space.s)
            }
        }
        .frame(minHeight: DesignTokens.Layout.rowMin)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private func trailingView(_ trailing: RowTrailing) -> some View {
        switch trailing {
        case .due(let text, let isAlert):
            DueLabel(text: text, isAlert: isAlert)
        case .key(let key):
            Text(key)
                .font(DesignTokens.TypeRole.key)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: DesignTokens.Layout.rowKeyMax, alignment: .trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
