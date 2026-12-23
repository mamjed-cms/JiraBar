import SwiftUI

/// E10: one statement in `.title2` semibold, the largest type in the window and the window's heading
/// (A11Y-11). One line; a statement headline may wrap to two. A redacted bar while loading, no shimmer.
struct HeaderAnchor: View {
    let anchor: AnchorContent

    var body: some View {
        Text(anchor.text)
            .font(DesignTokens.TypeRole.anchor)
            .foregroundStyle(.primary)
            .lineLimit(2)
            .truncationMode(.tail)
            .fixedSize(horizontal: false, vertical: true)
            .redacted(reason: anchor.isPlaceholder ? .placeholder : [])
            .accessibilityHidden(anchor.isPlaceholder)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHeading(.h1)
    }
}
