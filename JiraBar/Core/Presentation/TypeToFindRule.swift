import Foundation

/// The modifier keys a key-down carries, Foundation-only.
struct KeyModifiers: OptionSet, Hashable, Sendable {
    let rawValue: Int

    static let shift = KeyModifiers(rawValue: 1 << 0)
    static let control = KeyModifiers(rawValue: 1 << 1)
    static let option = KeyModifiers(rawValue: 1 << 2)
    static let command = KeyModifiers(rawValue: 1 << 3)
}

/// What the window's key monitor does with one key-down for type-to-find (§2.7.10, OD-V2, A24).
enum TypeToFindAction: Hashable, Sendable {
    /// Open find in the anchor's place with this text and focus the field; the key is consumed.
    case openFind(seed: String)
    /// Find is opening and the field is not yet focused: append, so fast typing loses nothing.
    case append(String)
    /// Find is opening and the field is not yet focused: Delete removes the last character.
    case deleteBackward
    /// Not this rule's key: dispatch normally.
    case pass
}

/// Pure decision for type-to-find. A letter or a digit with no ⌘, ⌃ or ⌥ (Shift allowed) opens find
/// seeded with it, before the list's type-select can see it; until the field is first responder every
/// printable key appends and Delete removes the last character; once focused, the field takes text keys.
enum TypeToFindRule {
    static func decide(
        characters: String,
        charactersIgnoringModifiers: String,
        modifiers: KeyModifiers,
        isDelete: Bool,
        findOpen: Bool,
        fieldFocused: Bool,
        menuTracking: Bool,
        hasList: Bool
    ) -> TypeToFindAction {
        guard !menuTracking, hasList else { return .pass }
        guard modifiers.isDisjoint(with: [.command, .control, .option]) else { return .pass }

        if findOpen {
            guard !fieldFocused else { return .pass }
            if isDelete { return .deleteBackward }
            return isPrintable(characters) ? .append(characters) : .pass
        }

        guard let first = charactersIgnoringModifiers.first, first.isLetter || first.isNumber,
              isPrintable(characters) else { return .pass }
        return .openFind(seed: characters)
    }

    /// Text a field would insert: no control characters and no function-key code points
    /// (arrows, Return, Esc, Tab and Delete are not printable).
    static func isPrintable(_ text: String) -> Bool {
        guard !text.isEmpty else { return false }
        return text.unicodeScalars.allSatisfy { scalar in
            !CharacterSet.controlCharacters.contains(scalar) && !(0xF700...0xF8FF).contains(scalar.value)
        }
    }
}
