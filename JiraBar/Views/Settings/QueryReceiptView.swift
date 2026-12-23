import SwiftUI

/// E7.6, the query receipt (settings DESIGN §2.2, §3.3, §3.5): what the latest replacement did, what
/// it replaced with "Put back query", then Jira's check. Query text and Jira's messages are
/// monospaced or callout, selectable and never truncated (F11, F13).
struct QueryReceiptView: View {
    @Bindable var model: SettingsModel
    let receipt: QueryReceipt

    static let visibleMessages = 5

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let lead = receipt.lead {
                Text(lead).font(.callout).foregroundStyle(.primary)
                if let text = receipt.leadQuery { query(text) }
            }
            if let replaced = receipt.replacedLine {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(replaced).font(.callout).foregroundStyle(.primary)
                        if let text = receipt.replacedQuery { query(text) }
                    }
                    .accessibilityElement(children: .combine)
                    Spacer()
                    if receipt.showsPutBack {
                        Button(SettingsCopy.putBackQuery) { model.putBack() }
                            .buttonStyle(.borderless)
                            .frame(minWidth: 24, minHeight: 24)
                            .contentShape(.rect)
                            .accessibilityLabel(SettingsCopy.putBackQueryLabel)
                            .accessibilityHint(SettingsCopy.putBackQueryHint)
                    }
                }
            }
            if let check = receipt.check {
                checkLine(check)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func query(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.callout.monospaced())
            .foregroundStyle(.primary)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func checkLine(_ check: QueryReceipt.CheckLine) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if check.showsProgress {
                    ProgressView().controlSize(.small)
                } else if let symbol = check.symbol {
                    Image(systemName: symbol)
                        .foregroundStyle(check.isError ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                        .accessibilityHidden(true)
                }
                Text(check.text).font(.callout).foregroundStyle(.primary)
            }
            let shown = model.showsAllMessages ? check.messages : Array(check.messages.prefix(Self.visibleMessages))
            ForEach(Array(shown.enumerated()), id: \.offset) { _, message in
                Text(verbatim: message)
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !model.showsAllMessages, check.messages.count > Self.visibleMessages {
                Button(SettingsCopy.andMore(check.messages.count - Self.visibleMessages)) {
                    model.showsAllMessages = true
                }
                .buttonStyle(.link)
                .font(.callout)
            }
        }
    }
}
