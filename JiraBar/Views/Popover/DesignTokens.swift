import AppKit
import SwiftUI

/// §2.3 tokens. Spacing uses only the four values; type roles are four sizes and two weights. Motion
/// lives in `MotionTokens`, shared with the Settings window.
enum DesignTokens {
    enum Space {
        static let xs = 4.0
        static let s = 8.0
        static let m = 12.0
        static let l = 16.0
    }

    enum Layout {
        static let width = 380.0
        static let maxHeight = 620.0
        /// Kept clear of the visible screen height (A7).
        static let screenMargin = 80.0
        /// Every collapsed row has this one height (the Things rhythm).
        static let rowHeight = 28.0
        /// A section title's line, tighter than a row so the title sits close to the rows it heads.
        static let titleHeight = 24.0
        /// Content sits this far from the window edges: the header, section titles and rows share it.
        static let contentInset = Space.m
        /// The selection and hover highlight is inset this far from the window edges, so it reaches
        /// `contentInset − highlightInset` beyond the row's content on each side.
        static let highlightInset = Space.xs
        static let highlightRadius = 6.0
        /// The leading column of every row: the marker dot, or a done-stage title's disclosure chevron.
        static let gutter = 12.0
        static let markerDot = 6.0
        static let stageSymbol = 14.0
        static let expandedSummaryLines = 2
        static let expansionLines = 4
        static let rowSummaryMin = 160.0
        static let rowDueMax = 64.0
        /// The Q13 badge form needs room for its symbol beside the label (§8 Q13).
        static let rowDueBadgeMax = 80.0
        static let rowKeyMax = 104.0
        static let statusNameMax = 140.0
        /// The column section titles start in: the stage symbols' leading edge.
        static let titleLeading = gutter
        /// The window's one text edge: the header, section titles, stage symbols, the statement block
        /// and the notices start here; marker dots and the done chevron hang in the gutter before it.
        static let textLeading = contentInset + gutter
        /// The summary's leading edge, which the expanded lines are indented to: gutter, stage symbol
        /// and its gap (46 pt from the window edge).
        static let summaryLeading = gutter + stageSymbol + Space.s
        static let expansionIndent = summaryLeading
        static let iconHitArea = 24.0
        /// The anchor's line and the find field that takes its place share this height, so the swap
        /// moves nothing below it.
        static let anchorLine = 28.0
        /// The owner-restored `hash` and `project` icons keep their menu size.
        static let metadataIcon = 12.0
        static let panelInset = 8.0
    }

    enum TypeRole {
        static let anchor = Font.title2.weight(.semibold)
        static let sectionTitle = Font.body.weight(.semibold)
        static let sectionCount = Font.body
        static let rowSummary = Font.body
        static let expandedSummary = Font.body.weight(.semibold)
        static let callout = Font.callout
        static let key = Font.callout.monospaced()
        static let statusLine = Font.footnote
        static let notice = Font.footnote
    }

    /// The soft, Things-like row highlights: system fills only, never a card or an opaque background.
    enum Highlight {
        /// The selected row: the accent at the quaternary level, so its text keeps its own colours.
        static let selection = AnyShapeStyle(.tint.quaternary)
        /// A row under the pointer.
        static let hover = AnyShapeStyle(.fill.quaternary)
    }

    /// Icons beside a line of text are centred on its capital letters, not sat on its baseline.
    enum Baseline {
        /// Half the cap height of the body font (rows and section titles).
        static let bodyCapCentre = NSFont.systemFont(ofSize: NSFont.systemFontSize).capHeight / 2
        /// Half the cap height of the callout font (trailing due, the expanded lines).
        static let calloutCapCentre = NSFont.preferredFont(forTextStyle: .callout).capHeight / 2
        /// Half the cap height of the footnote font (the status line).
        static let footnoteCapCentre = NSFont.preferredFont(forTextStyle: .footnote).capHeight / 2
    }
}

extension View {
    /// Aligns this icon's vertical centre with the centre of a text line's capitals, for an `HStack`
    /// aligned on `.firstTextBaseline`.
    func centredOnCapitals(_ capCentre: Double = DesignTokens.Baseline.bodyCapCentre) -> some View {
        alignmentGuide(.firstTextBaseline) { dimensions in
            dimensions[VerticalAlignment.center] + capCentre
        }
    }
}
