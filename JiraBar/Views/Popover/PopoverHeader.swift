import SwiftUI

/// The fixed header (§2.2 order 1 and 2), placed as a `safeAreaBar(edge: .top)` on the list so rows
/// soften under the system scroll edge effect; no background or divider of its own. The status line
/// (E3) with C1 and the gear (C3), the controls centred on the status text's first line, then the anchor
/// (E10) or, while find is open, the find field (E5) on the anchor's one line. The text starts on the
/// list's text edge, the column the section titles and stage symbols share, so the window reads from one
/// left edge. Motion: the anchor and the find field cross-fade, status-line text cross-fades, and the
/// anchor's count rolls in place; nothing in the header moves.
struct PopoverHeader<Model: PopoverModel>: View {
    @Bindable var model: Model

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var summary: PopoverSummary { model.summary }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.s) {
                StatusLineView(line: summary.statusLine)
                    .frame(maxWidth: .infinity, minHeight: DesignTokens.Layout.iconHitArea, alignment: .leading)
                HeaderButtonView(button: summary.statusLine?.button ?? .none, perform: model.perform)
                    .centredOnCapitals(DesignTokens.Baseline.footnoteCapCentre)
                GearMenuButton(model: model)
                    .centredOnCapitals(DesignTokens.Baseline.footnoteCapCentre)
            }
            ZStack(alignment: .leading) {
                if summary.isFindOpen {
                    FindField(text: $model.findText, anchors: model.anchors)
                        .transition(.opacity)
                } else {
                    HeaderAnchor(anchor: summary.anchor)
                        .transition(.opacity)
                }
            }
            .frame(minHeight: DesignTokens.Layout.anchorLine, alignment: .leading)
            .animation(MotionTokens.fade(MotionTokens.crossfade, reduceMotion: reduceMotion), value: summary.isFindOpen)
        }
        .padding(.leading, DesignTokens.Layout.textLeading)
        .padding(.trailing, DesignTokens.Layout.contentInset)
        .padding(.top, DesignTokens.Space.s)
        .padding(.bottom, DesignTokens.Space.m)
    }
}

/// E3: quiet when current (`.footnote` `.secondary`, one line, no symbol); the attention variant adds
/// a leading symbol and `.primary` semibold text wrapping to three lines.
private struct StatusLineView: View {
    let line: StatusLine?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let line {
            let attention = line.emphasis == .attention
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
                if let symbol = line.symbol {
                    Image(systemName: symbol)
                        .foregroundStyle(.primary)
                        .contentTransition(MotionTokens.symbolTransition(reduceMotion: reduceMotion))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(line.text)
                        .fontWeight(attention ? .semibold : .regular)
                        .foregroundStyle(attention ? .primary : .secondary)
                        .contentTransition(.opacity)
                    if let detail = line.detailText {
                        Text(detail)
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(attention ? 3 : 1)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: attention)
            }
            .font(DesignTokens.TypeRole.statusLine)
            .monospacedDigit()
            .animation(MotionTokens.fade(MotionTokens.crossfade, reduceMotion: reduceMotion), value: line)
            .accessibilityElement(children: .combine)
        } else {
            Color.clear.frame(height: 1).accessibilityHidden(true)
        }
    }
}

/// C1: "Refresh", the state's "Open Settings", or a small `ProgressView` in the same slot.
private struct HeaderButtonView: View {
    let button: HeaderButton
    let perform: (PopoverCommand) -> Void

    var body: some View {
        switch button {
        case .none:
            EmptyView()
        case .refresh:
            Button(PopoverCopy.refresh) { perform(.refresh) }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("\(PopoverCopy.refresh) (⌘R)")
        case .openSettings(let focus):
            Button(PopoverCopy.openSettings) { perform(.route(.settings(focus: focus))) }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("\(PopoverCopy.openSettings) (⌘,)")
        case .progress:
            ProgressView()
                .controlSize(.small)
                .frame(width: DesignTokens.Layout.iconHitArea, height: DesignTokens.Layout.iconHitArea)
                .accessibilityLabel(PopoverCopy.refreshing)
        }
    }
}
