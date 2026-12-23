import AppKit
import Foundation
import Testing

/// §8 Q13 (owner decision 2026-12-22): build the overdue due label in system red, measure the resolved
/// `systemRed` against the popover background stand-in (`windowBackgroundColor`, the snapshot renders'
/// backdrop) in light and dark, and switch to the badge form when either is under 4.5:1 (A11Y-01).
@MainActor
struct OverdueContrastTests {
    private static func luminance(_ color: NSColor, in appearanceName: NSAppearance.Name) throws -> Double {
        let appearance = try #require(NSAppearance(named: appearanceName))
        var resolved: NSColor?
        appearance.performAsCurrentDrawingAppearance {
            resolved = color.usingColorSpace(.sRGB)
        }
        let rgb = try #require(resolved)
        return OverdueDueStyle.relativeLuminance(
            red: Double(rgb.redComponent), green: Double(rgb.greenComponent), blue: Double(rgb.blueComponent)
        )
    }

    static func ratio(in appearanceName: NSAppearance.Name) throws -> Double {
        OverdueDueStyle.contrastRatio(
            try luminance(.systemRed, in: appearanceName),
            try luminance(.windowBackgroundColor, in: appearanceName)
        )
    }

    @Test func theShippedFormMatchesTheMeasurement() throws {
        let light = try Self.ratio(in: .aqua)
        let dark = try Self.ratio(in: .darkAqua)
        let measured = "systemRed on windowBackgroundColor: light \(String(format: "%.2f", light)):1, dark \(String(format: "%.2f", dark)):1"
        Attachment.record(measured, named: "overdue-contrast.txt")
        print("Q13 \(measured)")
        #expect(OverdueDueStyle.shipped == OverdueDueStyle.form(lightContrast: light, darkContrast: dark), "\(measured)")
    }

    @Test func wcagMath() {
        let white = OverdueDueStyle.relativeLuminance(red: 1, green: 1, blue: 1)
        let black = OverdueDueStyle.relativeLuminance(red: 0, green: 0, blue: 0)
        #expect(abs(OverdueDueStyle.contrastRatio(white, black) - 21) < 0.001)
        #expect(OverdueDueStyle.contrastRatio(white, white) == 1)
        #expect(OverdueDueStyle.form(lightContrast: 4.5, darkContrast: 7) == .redText)
        #expect(OverdueDueStyle.form(lightContrast: 3.2, darkContrast: 7) == .badgeSymbol)
    }
}
