import SwiftUI

/// A collapsed row's line (§2.2 order 5): one line on the shared column guides. The gutter holds the
/// marker dot, then the stage symbol and its gap, then the priority mark in the summary's run, the
/// summary, and the trailing due (or the key in find results), right-aligned with tabular digits.
/// Icons are centred on the summary's capitals and every text shares its baseline. Selected, the
/// summary turns semibold and may take a second line (OD-V1); the soft highlight leaves the colours
/// as they are, so the overdue form shows on the selected row too.
struct IssueRow: View {
    let row: ListRow
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            MarkerDot(marker: row.marker)
                .centredOnCapitals()
            StageSymbol(stage: row.stage, isPending: row.isMovePending)
                .centredOnCapitals()
                .padding(.trailing, DesignTokens.Space.s)
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
                if row.showsPriorityMark {
                    PriorityMark()
                        .centredOnCapitals()
                }
                Text(row.title)
                    .font(isSelected ? DesignTokens.TypeRole.expandedSummary : DesignTokens.TypeRole.rowSummary)
                    .lineLimit(isSelected ? DesignTokens.Layout.expandedSummaryLines : 1)
                    .truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minWidth: DesignTokens.Layout.rowSummaryMin, maxWidth: .infinity, alignment: .leading)
            if let trailing = row.trailing {
                RowTrailingView(trailing: trailing)
                    .padding(.leading, DesignTokens.Space.s)
            }
        }
        .padding(.vertical, DesignTokens.Space.xs)
    }
}

/// The trailing due label, or the key in find results (OD-V3).
private struct RowTrailingView: View {
    let trailing: RowTrailing

    var body: some View {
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
