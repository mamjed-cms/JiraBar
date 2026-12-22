import SwiftUI

/// The detail's whole line budget, laid out invisibly so E1 has the same height whatever it holds (D9):
/// reason line, 3 summary lines, status line, facts line, metadata line, button row. Built from the
/// same type roles and controls as the content, so the height follows the text size.
struct DetailLineBudget: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.s) {
            VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
                Text(verbatim: " ")
                    .font(DesignTokens.TypeRole.reasonLine)
                Text(verbatim: " ")
                    .font(DesignTokens.TypeRole.detailSummary)
                    .lineLimit(DesignTokens.Layout.summaryLines, reservesSpace: true)
            }
            VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
                HStack {
                    Text(verbatim: " ")
                    Button(PopoverCopy.moveButton) {}
                        .buttonStyle(.bordered)
                }
                Text(verbatim: " ")
                Text(verbatim: " ")
            }
            .font(DesignTokens.TypeRole.callout)
            HStack {
                Spacer()
                Button(PopoverCopy.openInJira) {}
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .disabled(true)
        .hidden()
        .accessibilityHidden(true)
    }
}
