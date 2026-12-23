import Foundation

/// The JQL tokenizer behind the builder and the paste reader (settings DESIGN §2.5, §6, §6.1).
///
/// It splits a query into its top-level `AND` conditions and its `ORDER BY`, outside quotes and
/// brackets, keeping each condition's original text so a condition the facets cannot show is written
/// back byte for byte (OD-Q6). It never evaluates JQL; Jira's check does that.
enum JQLClauses {
    // MARK: - Tokens

    enum Token: Hashable, Sendable {
        /// A run of characters that are not white space, quotes or JQL punctuation.
        case word(String)
        /// A double- or single-quoted string, unescaped.
        case quoted(String)
        /// `(`, `)`, `,`, `[`, `]`, `=`, `!=`, `~`, `!~`, `<`, `<=`, `>`, `>=` or `!`.
        case symbol(String)
    }

    struct LexedToken: Hashable, Sendable {
        let token: Token
        let range: Range<String.Index>
    }

    // MARK: - Split

    /// One top-level condition: its original text (trimmed) and whether it is negated with `NOT`.
    struct Segment: Hashable, Sendable {
        let text: String
        let tokens: [Token]
        let isNegated: Bool
    }

    struct Split: Hashable, Sendable {
        /// The top-level conditions joined by `AND` (or `OR`), in order.
        var segments: [Segment]
        /// The text after `ORDER BY`, trimmed; `nil` when there is none.
        var sort: String?
        /// True when a top-level `OR` or `NOT` joins or negates conditions.
        var hasOrOrNot: Bool

        var conditions: [String] { segments.map(\.text) }
    }

    /// Splits `text`, or returns `nil` when JiraBar can't read it: unbalanced quotes or brackets, an
    /// empty condition between two joins, or an `ORDER BY` with nothing after it.
    static func split(_ text: String) -> Split? {
        guard let tokens = lex(text) else { return nil }
        var segments: [Segment] = []
        var current: [LexedToken] = []
        var depth = 0
        var squareDepth = 0
        var hasOrOrNot = false
        var sort: String?
        var index = 0

        func closeSegment() -> Bool {
            guard let first = current.first, let last = current.last else { return false }
            var body = current.map(\.token)
            var negated = false
            if let lead = body.first, isNegation(lead) {
                negated = true
                hasOrOrNot = true
                body.removeFirst()
                guard !body.isEmpty else { return false }
            }
            segments.append(Segment(
                text: String(text[first.range.lowerBound..<last.range.upperBound]),
                tokens: body,
                isNegated: negated
            ))
            current = []
            return true
        }

        while index < tokens.count {
            let lexed = tokens[index]
            switch lexed.token {
            case .symbol("("): depth += 1
            case .symbol(")"):
                depth -= 1
                if depth < 0 { return nil }
            case .symbol("["): squareDepth += 1
            case .symbol("]"):
                squareDepth -= 1
                if squareDepth < 0 { return nil }
            default: break
            }
            if depth == 0, squareDepth == 0, case .word(let word) = lexed.token {
                let lower = word.lowercased()
                if lower == "and" || lower == "&&" {
                    guard closeSegment() else { return nil }
                    index += 1
                    continue
                }
                if lower == "or" || lower == "||" {
                    hasOrOrNot = true
                    guard closeSegment() else { return nil }
                    index += 1
                    continue
                }
                if lower == "order", index + 1 < tokens.count,
                   case .word(let next) = tokens[index + 1].token, next.lowercased() == "by" {
                    if !current.isEmpty { guard closeSegment() else { return nil } }
                    else if !segments.isEmpty { return nil }
                    guard index + 2 < tokens.count else { return nil }
                    let start = tokens[index + 2].range.lowerBound
                    sort = String(text[start...]).trimmingCharacters(in: .whitespacesAndNewlines)
                    index = tokens.count
                    break
                }
            }
            current.append(lexed)
            index += 1
        }
        guard depth == 0, squareDepth == 0 else { return nil }
        if sort == nil {
            if !current.isEmpty {
                guard closeSegment() else { return nil }
            } else if !segments.isEmpty {
                // A trailing join with nothing after it.
                return nil
            }
        }
        return Split(segments: segments, sort: sort, hasOrOrNot: hasOrOrNot)
    }

    private static func isNegation(_ token: Token) -> Bool {
        switch token {
        case .word(let word): word.lowercased() == "not"
        case .symbol("!"): true
        default: false
        }
    }

    // MARK: - Lexer

    private static let punctuation: Set<Character> = ["(", ")", ",", "[", "]", "=", "!", "<", ">", "~"]

    /// Returns `nil` for an unterminated quote.
    static func lex(_ text: String) -> [LexedToken]? {
        var tokens: [LexedToken] = []
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            if character.isWhitespace {
                index = text.index(after: index)
                continue
            }
            let start = index
            if character == "\"" || character == "'" {
                var value = ""
                var cursor = text.index(after: index)
                var closed = false
                while cursor < text.endIndex {
                    let next = text[cursor]
                    if next == "\\" {
                        let escaped = text.index(after: cursor)
                        guard escaped < text.endIndex else { return nil }
                        value.append(text[escaped])
                        cursor = text.index(after: escaped)
                        continue
                    }
                    if next == character {
                        closed = true
                        cursor = text.index(after: cursor)
                        break
                    }
                    value.append(next)
                    cursor = text.index(after: cursor)
                }
                guard closed else { return nil }
                tokens.append(LexedToken(token: .quoted(value), range: start..<cursor))
                index = cursor
                continue
            }
            if punctuation.contains(character) {
                var symbol = String(character)
                var cursor = text.index(after: index)
                if (character == "!" || character == "<" || character == ">"), cursor < text.endIndex {
                    let next = text[cursor]
                    if next == "=" || (character == "!" && next == "~") {
                        symbol.append(next)
                        cursor = text.index(after: cursor)
                    }
                }
                tokens.append(LexedToken(token: .symbol(symbol), range: start..<cursor))
                index = cursor
                continue
            }
            var cursor = index
            while cursor < text.endIndex {
                let next = text[cursor]
                if next.isWhitespace || next == "\"" || next == "'" || punctuation.contains(next) { break }
                cursor = text.index(after: cursor)
            }
            tokens.append(LexedToken(token: .word(String(text[index..<cursor])), range: start..<cursor))
            index = cursor
        }
        return tokens
    }

    // MARK: - Conditions

    indirect enum Value: Hashable, Sendable {
        case word(String)
        case quoted(String)
        case function(name: String, arguments: [Value])

        /// The text of a plain or quoted value; `nil` for a function.
        var text: String? {
            switch self {
            case .word(let word): word
            case .quoted(let quoted): quoted
            case .function: nil
            }
        }

        /// True for `name()` with no arguments, comparing the name case-insensitively.
        func isCall(_ name: String) -> Bool {
            if case .function(let called, let arguments) = self {
                return called.lowercased() == name.lowercased() && arguments.isEmpty
            }
            return false
        }
    }

    /// A field, operator, value condition read strictly: nothing left over.
    struct Condition: Hashable, Sendable {
        /// Lower-cased; a quoted field is unquoted.
        let field: String
        /// Lower-cased, single-spaced: `=`, `!=`, `in`, `not in`, `is`, `is not`, `was`, ….
        let op: String
        let values: [Value]
        /// True for a bracketed list `(…)`.
        let isList: Bool
    }

    /// Reads one segment strictly as field, operator, value; `nil` when anything else is there
    /// (another shape, a history predicate, a bracketed group).
    static func condition(_ tokens: [Token]) -> Condition? {
        guard let (field, afterField) = readField(tokens, from: 0),
              let (op, afterOperator) = readOperator(tokens, from: afterField),
              op != "changed"
        else { return nil }
        guard let (values, isList, end) = readValues(tokens, from: afterOperator), end == tokens.count else {
            return nil
        }
        return Condition(field: field, op: op, values: values, isList: isList)
    }

    /// Reads one condition's text strictly.
    static func condition(_ text: String) -> Condition? {
        guard let tokens = lex(text) else { return nil }
        return condition(tokens.map(\.token))
    }

    /// A field and operator followed by something, or a bracketed group: the shape of a JQL condition,
    /// without checking what follows the operator (history predicates such as `BEFORE` are allowed).
    static func isConditionShaped(_ tokens: [Token]) -> Bool {
        if tokens.first == .symbol("("), tokens.last == .symbol(")") { return true }
        guard let (_, afterField) = readField(tokens, from: 0),
              let (op, afterOperator) = readOperator(tokens, from: afterField)
        else { return false }
        return op == "changed" || afterOperator < tokens.count
    }

    /// True when `text` reads whole as JQL (§2.5): balanced quotes and brackets, conditions joined only
    /// by `AND`, `OR` or `NOT`, an optional `ORDER BY`, every condition shaped like one, and at least
    /// one strict field, operator, value condition on an identifier field.
    static func looksLikeJQL(_ text: String) -> Bool {
        guard let split = split(text), !split.segments.isEmpty else { return false }
        guard split.segments.allSatisfy({ isConditionShaped($0.tokens) }) else { return false }
        return split.segments.contains { condition($0.tokens) != nil }
    }

    // MARK: - Writing

    /// A double-quoted JQL value with `\` and `"` escaped by a backslash (A31).
    static func quote(_ value: String) -> String {
        var escaped = ""
        for character in value {
            if character == "\\" || character == "\"" { escaped.append("\\") }
            escaped.append(character)
        }
        return "\"\(escaped)\""
    }

    // MARK: - Internals

    private static func isIdentifier(_ word: String) -> Bool {
        !word.isEmpty && word.unicodeScalars.allSatisfy { scalar in
            CharacterSet.alphanumerics.contains(scalar) || scalar == "_" || scalar == "."
        }
    }

    private static func readField(_ tokens: [Token], from start: Int) -> (String, Int)? {
        guard start < tokens.count else { return nil }
        switch tokens[start] {
        case .quoted(let name):
            guard !name.isEmpty else { return nil }
            return (name.lowercased(), start + 1)
        case .word(let word):
            guard isIdentifier(word) else { return nil }
            // `cf[10010]`
            if word.lowercased() == "cf", start + 3 < tokens.count,
               tokens[start + 1] == .symbol("["),
               case .word(let number) = tokens[start + 2], number.allSatisfy(\.isNumber),
               tokens[start + 3] == .symbol("]") {
                return ("cf[\(number)]", start + 4)
            }
            return (word.lowercased(), start + 1)
        case .symbol:
            return nil
        }
    }

    private static let symbolOperators: Set<String> = ["=", "!=", "~", "!~", "<", "<=", ">", ">="]

    private static func readOperator(_ tokens: [Token], from start: Int) -> (String, Int)? {
        guard start < tokens.count else { return nil }
        if case .symbol(let symbol) = tokens[start], symbolOperators.contains(symbol) {
            return (symbol, start + 1)
        }
        func word(at index: Int) -> String? {
            guard index < tokens.count, case .word(let word) = tokens[index] else { return nil }
            return word.lowercased()
        }
        switch word(at: start) {
        case "in": return ("in", start + 1)
        case "changed": return ("changed", start + 1)
        case "not":
            return word(at: start + 1) == "in" ? ("not in", start + 2) : nil
        case "is":
            return word(at: start + 1) == "not" ? ("is not", start + 2) : ("is", start + 1)
        case "was":
            switch word(at: start + 1) {
            case "in": return ("was in", start + 2)
            case "not":
                return word(at: start + 2) == "in" ? ("was not in", start + 3) : ("was not", start + 2)
            default: return ("was", start + 1)
            }
        default: return nil
        }
    }

    /// A single value, or a bracketed list of values. Returns the values, whether it was a list, and
    /// the index after it.
    private static func readValues(_ tokens: [Token], from start: Int) -> ([Value], Bool, Int)? {
        guard start < tokens.count else { return nil }
        if tokens[start] == .symbol("(") {
            var values: [Value] = []
            var index = start + 1
            if index < tokens.count, tokens[index] == .symbol(")") { return nil }
            while index < tokens.count {
                guard let (value, next) = readValue(tokens, from: index) else { return nil }
                values.append(value)
                index = next
                guard index < tokens.count else { return nil }
                if tokens[index] == .symbol(",") { index += 1; continue }
                if tokens[index] == .symbol(")") { return (values, true, index + 1) }
                return nil
            }
            return nil
        }
        guard let (value, next) = readValue(tokens, from: start) else { return nil }
        return ([value], false, next)
    }

    private static func readValue(_ tokens: [Token], from start: Int) -> (Value, Int)? {
        guard start < tokens.count else { return nil }
        switch tokens[start] {
        case .quoted(let value):
            return (.quoted(value), start + 1)
        case .word(let word):
            let next = start + 1
            guard next < tokens.count, tokens[next] == .symbol("(") else { return (.word(word), next) }
            guard isIdentifier(word) else { return nil }
            var arguments: [Value] = []
            var index = next + 1
            if index < tokens.count, tokens[index] == .symbol(")") {
                return (.function(name: word, arguments: []), index + 1)
            }
            while index < tokens.count {
                guard let (argument, after) = readValue(tokens, from: index) else { return nil }
                arguments.append(argument)
                index = after
                guard index < tokens.count else { return nil }
                if tokens[index] == .symbol(",") { index += 1; continue }
                if tokens[index] == .symbol(")") { return (.function(name: word, arguments: arguments), index + 1) }
                return nil
            }
            return nil
        case .symbol:
            return nil
        }
    }
}
