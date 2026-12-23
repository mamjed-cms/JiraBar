import SwiftUI

/// E4 section title (§2.2 order 3): the title in `.body` semibold, then the count in `.body` `.secondary`
/// with tabular digits after an 8 pt gap; no symbol, fill or rule. Done-stage titles lead with the
/// disclosure indicator, are a stop for ↑↓ and expand or collapse on a click (§2.7.11).
struct SectionTitle: View {
    let section: ListSection
    let isFirst: Bool
    let toggle: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.s) {
            if section.isDoneStage {
                Image(systemName: PopoverSymbols.disclosure)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(section.isCollapsed ? 0 : 90))
                    .animation(reduceMotion ? nil : .default, value: section.isCollapsed)
                    .frame(width: DesignTokens.Layout.gutter)
                    .accessibilityHidden(true)
            }
            Text(section.title ?? "")
                .font(DesignTokens.TypeRole.sectionTitle)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
            Text("\(section.count)")
                .font(DesignTokens.TypeRole.sectionCount)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer(minLength: 0)
        }
        .padding(.top, isFirst ? DesignTokens.Space.s : DesignTokens.Space.l)
        .padding(.bottom, DesignTokens.Space.xs)
        .contentShape(.rect)
        .onTapGesture {
            if section.isDoneStage { toggle() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(section.accessibilityLabel)
        .accessibilityValue(section.isDoneStage ? (section.isCollapsed ? PopoverCopy.collapsed : PopoverCopy.expanded) : "")
        .accessibilityAddTraits(.isHeader)
        .accessibilityHeading(.h2)
        .accessibilityAction {
            if section.isDoneStage { toggle() }
        }
    }
}
