import SwiftUI

/// E6 trailing due (§4.4): `.callout` `.secondary` with tabular digits, right-aligned. An overdue label
/// on a "Needs you" row takes the form the Q13 measurement chose (`OverdueDueStyle.shipped`): red text,
/// or `.primary` semibold text with a small red `calendar.badge.exclamationmark` before it.
struct DueLabel: View {
    let text: String
    let isAlert: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            if isAlert, OverdueDueStyle.shipped == .badgeSymbol {
                Image(systemName: OverdueDueStyle.badgeSymbol)
                    .imageScale(.small)
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(.red)
                    .centredOnCapitals(DesignTokens.Baseline.calloutCapCentre)
                    .accessibilityHidden(true)
            }
            Text(text)
                .fontWeight(isBadge ? .semibold : .regular)
                .foregroundStyle(textStyle)
        }
        .font(DesignTokens.TypeRole.callout)
        .monospacedDigit()
        .lineLimit(1)
        .frame(maxWidth: isBadge ? DesignTokens.Layout.rowDueBadgeMax : DesignTokens.Layout.rowDueMax, alignment: .trailing)
        .fixedSize(horizontal: true, vertical: false)
    }

    private var isBadge: Bool { isAlert && OverdueDueStyle.shipped == .badgeSymbol }

    private var textStyle: AnyShapeStyle {
        guard isAlert else { return AnyShapeStyle(.secondary) }
        return OverdueDueStyle.shipped == .badgeSymbol ? AnyShapeStyle(.primary) : AnyShapeStyle(.red)
    }
}
