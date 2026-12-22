import SwiftUI

/// E3: one sync condition at a time (§3 precedence). Quiet when current; the attention variant adds a
/// leading symbol, primary semibold text, and a labelled Refresh or the state's fix button.
struct SyncRail: View {
    let rail: RailContent
    let perform: (PopoverCommand) -> Void

    private var isAttention: Bool { rail.emphasis == .attention }

    var body: some View {
        HStack(alignment: .center, spacing: DesignTokens.Space.s) {
            if let symbol = rail.symbol {
                Image(systemName: symbol)
                    .foregroundStyle(.primary)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(rail.text)
                    .fontWeight(isAttention ? .semibold : .regular)
                    .foregroundStyle(isAttention ? .primary : .secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if let detail = rail.detailText {
                    Text(detail)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .truncationMode(.tail)
                }
            }
            .monospacedDigit()
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            RailButtonView(button: rail.button, perform: perform)
        }
        .font(DesignTokens.TypeRole.rail)
        .padding(.horizontal, DesignTokens.Space.m)
        .frame(minHeight: DesignTokens.Layout.railHeight)
    }
}

/// C1: Refresh now, the labelled Refresh, a fix button, or progress in the same frame.
private struct RailButtonView: View {
    let button: RailButton
    let perform: (PopoverCommand) -> Void

    var body: some View {
        switch button {
        case .refreshIcon:
            Button(PopoverCopy.refreshNow, systemImage: PopoverSymbols.refresh, action: refresh)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .frame(width: DesignTokens.Layout.iconHitArea, height: DesignTokens.Layout.iconHitArea)
                .contentShape(.rect)
                .help("\(PopoverCopy.refreshNow) (⌘R)")
        case .refreshLabelled:
            Button(PopoverCopy.refresh, systemImage: PopoverSymbols.refresh, action: refresh)
                .labelStyle(.titleAndIcon)
                .buttonStyle(.borderless)
                .controlSize(.small)
                .help("\(PopoverCopy.refresh) (⌘R)")
        case .openSettings(let focus):
            Button(PopoverCopy.openSettings) { perform(.route(.settings(focus: focus))) }
                .buttonStyle(.borderless)
                .controlSize(.small)
        case .progress:
            ProgressView()
                .controlSize(.small)
                .frame(width: DesignTokens.Layout.iconHitArea, height: DesignTokens.Layout.iconHitArea)
                .accessibilityLabel(PopoverCopy.railUpdating)
        case .none:
            EmptyView()
        }
    }

    private func refresh() {
        perform(.refresh)
    }
}
