import SwiftUI

/// E1 to E3 (settings DESIGN §2.2, §3.1): the form's `safeAreaBar`, never scrolling. E1 is the
/// window's one anchor and its level-1 heading.
struct StatusSection: View {
    let model: SettingsModel
    var focus: FocusState<SettingsField?>.Binding

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let block = model.summary(now: context.date).block
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    symbol(block)
                    Text(block.headline.text)
                        .font(.title2)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .help(block.siteURL ?? "")
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityHeading(.h1)
                        .accessibilityValue(block.headline.site == nil ? "" : (block.siteURL ?? ""))
                }
                HStack(spacing: 6) {
                    if block.detailShowsProgress {
                        ProgressView().controlSize(.small)
                    }
                    Text(block.detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !block.links.isEmpty {
                    HStack(spacing: 12) {
                        ForEach(block.links, id: \.self) { link in
                            Button(link.title) { go(to: link.field) }
                                .buttonStyle(.link)
                                .font(.callout)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            // §2.2 fallback: the first render showed scrolled rows through the hard edge effect, so
            // the bar takes the system bar material (OD-V1: no custom colour).
            .background(.bar)
        }
    }

    @ViewBuilder
    private func symbol(_ block: StatusBlock) -> some View {
        if let name = block.symbol {
            Image(systemName: name)
                .font(.title2)
                .foregroundStyle(block.isRed ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                .accessibilityHidden(true)
        } else {
            ProgressView()
                .controlSize(.small)
                .accessibilityHidden(true)
        }
    }

    private func go(to field: SettingsField) {
        if field == .advancedQuery { model.advancedExpanded = true }
        focus.wrappedValue = field
    }
}
