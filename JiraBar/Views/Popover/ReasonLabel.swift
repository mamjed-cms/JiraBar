import SwiftUI

/// A row's reason in its short form. In "Needs you" it carries its reason symbol (red only for overdue);
/// elsewhere it is plain secondary text, so issues that do not need you never wear the exception encoding (F8).
struct ReasonLabel: View {
    let text: String
    let symbol: String?
    let isAlert: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
            if let symbol {
                Image(systemName: symbol)
                    .foregroundStyle(isAlert ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                    .accessibilityHidden(true)
            }
            Text(text)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .font(DesignTokens.TypeRole.callout)
        .frame(maxWidth: DesignTokens.Layout.rowReasonMax, alignment: .trailing)
        .fixedSize(horizontal: false, vertical: true)
    }
}
