import Foundation

/// The issue limit (`maxResults`): a whole number of 1 or more (A14).
enum ResultLimit {
    static func parse(_ text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.allSatisfy(\.isASCII), trimmed.allSatisfy(\.isNumber),
              let value = Int(trimmed), value >= 1
        else { return nil }
        return value
    }
}
