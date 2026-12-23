import SwiftUI

/// E10: one statement in `.title2` semibold, the largest type in the window and the window's heading
/// (A11Y-11). One line; a statement headline may wrap to two. A redacted bar while loading, no shimmer.
/// A changed count rolls in place.
struct HeaderAnchor: View {
    let anchor: AnchorContent

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(anchor.text)
            .font(DesignTokens.TypeRole.anchor)
            .foregroundStyle(.primary)
            .lineLimit(2)
            .truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(MotionTokens.countTransition(reduceMotion: reduceMotion))
            .animation(MotionTokens.fade(MotionTokens.count, reduceMotion: reduceMotion), value: anchor.text)
            .redacted(reason: anchor.isPlaceholder ? .placeholder : [])
            .accessibilityHidden(anchor.isPlaceholder)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHeading(.h1)
    }
}
