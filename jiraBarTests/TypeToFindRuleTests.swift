import Foundation
import Testing

/// Type-to-find (§2.7.10, OD-V2, A24): typed letters reach find before the list's type-select.
struct TypeToFindRuleTests {
    private func decide(
        _ characters: String,
        ignoring: String? = nil,
        modifiers: KeyModifiers = [],
        isDelete: Bool = false,
        findOpen: Bool = false,
        fieldFocused: Bool = false,
        menuTracking: Bool = false,
        hasList: Bool = true
    ) -> TypeToFindAction {
        TypeToFindRule.decide(
            characters: characters, charactersIgnoringModifiers: ignoring ?? characters.lowercased(),
            modifiers: modifiers, isDelete: isDelete, findOpen: findOpen, fieldFocused: fieldFocused,
            menuTracking: menuTracking, hasList: hasList
        )
    }

    @Test(arguments: ["a", "Z", "7", "é"])
    func aLetterOrDigitOpensFindWithItAsTheSeed(key: String) {
        #expect(decide(key) == .openFind(seed: key))
    }

    @Test func shiftIsAllowed() {
        #expect(decide("A", ignoring: "a", modifiers: .shift) == .openFind(seed: "A"))
    }

    @Test(arguments: [KeyModifiers.command, .control, .option, [.command, .shift]])
    func commandControlAndOptionPass(modifiers: KeyModifiers) {
        #expect(decide("f", modifiers: modifiers) == .pass)
        #expect(decide("f", modifiers: modifiers, findOpen: true) == .pass)
    }

    @Test("With find closed, Space, punctuation, arrows, Return, Esc, Tab and Delete pass")
    func nonAlphanumericKeysPassWithFindClosed() {
        let downArrow = String(UnicodeScalar(0xF701)!)
        for key in [" ", "-", ".", "/", downArrow, "\r", "\u{1B}", "\t"] {
            #expect(decide(key, ignoring: key) == .pass, "\(key.unicodeScalars.map(\.value))")
        }
        #expect(decide("\u{7F}", ignoring: "\u{7F}", isDelete: true) == .pass)
    }

    @Test("While find opens and the field is not yet focused, every printable key appends")
    func fastTypingLosesNothing() {
        for key in ["b", "C", "-", "1", " ", "."] {
            #expect(decide(key, ignoring: key, findOpen: true) == .append(key))
        }
        #expect(decide("\u{7F}", ignoring: "\u{7F}", isDelete: true, findOpen: true) == .deleteBackward)
        let downArrow = String(UnicodeScalar(0xF701)!)
        #expect(decide(downArrow, ignoring: downArrow, findOpen: true) == .pass)
        #expect(decide("\r", ignoring: "\r", findOpen: true) == .pass)
    }

    @Test func onceTheFieldIsFocusedItTakesTextKeys() {
        #expect(decide("a", findOpen: true, fieldFocused: true) == .pass)
        #expect(decide("\u{7F}", ignoring: "\u{7F}", isDelete: true, findOpen: true, fieldFocused: true) == .pass)
    }

    @Test func nothingInNoListStatesOrWhileAMenuTracks() {
        #expect(decide("a", hasList: false) == .pass)
        #expect(decide("a", menuTracking: true) == .pass)
        #expect(decide("a", findOpen: true, menuTracking: true) == .pass)
    }
}
