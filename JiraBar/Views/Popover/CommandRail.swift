import SwiftUI

/// C2 Settings and C3 More, then the update notice as the last row (P4).
struct CommandRail<Model: PopoverModel>: View {
    let model: Model

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: DesignTokens.Space.s) {
                Button(PopoverCopy.settings, systemImage: PopoverSymbols.settings, action: openSettings)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .frame(width: DesignTokens.Layout.iconHitArea, height: DesignTokens.Layout.iconHitArea)
                    .contentShape(.rect)
                    .help(PopoverCopy.settingsHelp)
                if let label = model.summary.fixtureLabel {
                    Text(label)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                MoreButton(model: model)
            }
            .padding(.horizontal, DesignTokens.Space.m)
            .frame(height: DesignTokens.Layout.commandRailHeight)
            if model.summary.hasUpdate, let url = model.releaseURL {
                UpdateNoticeRow(url: url, perform: model.perform)
            }
        }
    }

    private func openSettings() {
        model.perform(.route(.settings(focus: nil)))
    }
}
