import SwiftUI

/// One dense line: stage symbol, summary, then trailing reason, marker and key (§2.2, order 4).
struct IssueRow: View {
    let row: ListRow

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
            StageSymbol(stage: row.stage, isPending: row.isMovePending)
            Text(row.title)
                .font(DesignTokens.TypeRole.rowSummary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(minWidth: DesignTokens.Layout.rowSummaryMin, maxWidth: .infinity, alignment: .leading)
            if let reason = row.reasonLabel {
                ReasonLabel(text: reason, symbol: row.reasonSymbol, isAlert: row.reasonSymbolIsAlert)
            }
            if let marker = row.marker {
                MarkerSymbol(marker: marker)
            }
            if row.stage != nil {
                Text(row.key)
                    .font(DesignTokens.TypeRole.key)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: DesignTokens.Layout.rowKeyMax, alignment: .trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(minHeight: DesignTokens.Layout.rowMin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityValue(row.accessibilityValue ?? "")
    }
}
