import SwiftUI

/// E6 trailing due (§4.4): `.callout` `.secondary` with tabular digits. An overdue label on an
/// unselected "Needs you" row takes the form the Q13 measurement chose (`OverdueDueStyle.shipped`):
/// red text, or `.primary` semibold text with a small red `calendar.badge.exclamationmark` before it.
struct DueLabel: View {
    let text: String
    let isAlert: Bool

    var body: some View {
        Group {
            if isAlert, OverdueDueStyle.shipped == .badgeSymbol {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Image(systemName: OverdueDueStyle.badgeSymbol)
                        .imageScale(.small)
                        .foregroundStyle(.red)
                        .accessibilityHidden(true)
                    Text(text)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                }
                .frame(maxWidth: DesignTokens.Layout.rowDueBadgeMax, alignment: .trailing)
            } else {
                Text(text)
                    .foregroundStyle(isAlert ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                    .frame(maxWidth: DesignTokens.Layout.rowDueMax, alignment: .trailing)
            }
        }
        .font(DesignTokens.TypeRole.callout)
        .monospacedDigit()
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
    }
}
