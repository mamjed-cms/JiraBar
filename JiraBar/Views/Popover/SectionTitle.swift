import SwiftUI

/// E4 section title (§2.2 order 3): the title in `.body` semibold, then the count in `.body` `.secondary`
/// with tabular digits after an 8 pt gap; no symbol, fill or rule. Titles start on the stage symbols'
/// column, with more space above (12 pt, plus the line's own) than below. Done-stage titles carry the disclosure chevron in
/// the gutter, are a stop for ↑↓, take the selection highlight and expand or collapse on a click
/// (§2.7.11); the chevron turns on the disclosure spring and counts roll in place.
struct SectionTitle: View {
    let section: ListSection
    let isFirst: Bool
    let isSelected: Bool
    let click: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HighlightedLine(isSelected: isSelected, showsHover: section.isDoneStage, height: DesignTokens.Layout.titleHeight) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                ZStack {
                    if section.isDoneStage {
                        Image(systemName: PopoverSymbols.disclosure)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .rotationEffect(.degrees(section.isCollapsed ? 0 : 90))
                            .animation(
                                MotionTokens.movement(MotionTokens.disclosure, reduceMotion: reduceMotion),
                                value: section.isCollapsed
                            )
                    }
                }
                .frame(width: DesignTokens.Layout.titleLeading)
                .centredOnCapitals()
                .accessibilityHidden(true)
                Text(section.title ?? "")
                    .font(DesignTokens.TypeRole.sectionTitle)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.trailing, DesignTokens.Space.s)
                Text("\(section.count)")
                    .font(DesignTokens.TypeRole.sectionCount)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(MotionTokens.countTransition(reduceMotion: reduceMotion))
                    .animation(MotionTokens.fade(MotionTokens.count, reduceMotion: reduceMotion), value: section.count)
                Spacer(minLength: 0)
            }
        }
        .onTapGesture(perform: tap)
        .padding(.top, isFirst ? 0 : DesignTokens.Space.m)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(section.accessibilityLabel)
        .accessibilityValue(section.isDoneStage ? (section.isCollapsed ? PopoverCopy.collapsed : PopoverCopy.expanded) : "")
        .accessibilityAddTraits(section.isDoneStage ? [.isHeader, .isButton] : .isHeader)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHeading(.h2)
        .accessibilityAction(.default, tap)
    }

    private func tap() {
        if section.isDoneStage { click() }
    }
}
