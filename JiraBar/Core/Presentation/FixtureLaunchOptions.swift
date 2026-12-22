#if DEBUG
import Foundation

/// The DEBUG launch arguments of §7.1, parsed from `ProcessInfo.processInfo.arguments` only, never
/// through `UserDefaults` or `Defaults`, so no defaults key is created or read. Pure.
struct FixtureLaunchOptions: Hashable, Sendable {
    enum Presentation: String, Sendable {
        case popover
        case panel
    }

    enum Appearance: String, Sendable {
        case light
        case dark
    }

    enum Command: Hashable, Sendable {
        case run(FixtureLaunchOptions)
        /// `-JiraBarFixture list`: print every name and exit 0.
        case list
        /// An unknown or missing name: print the list to standard error and exit 64.
        case unknown(String)
    }

    static let fixtureArgument = "-JiraBarFixture"
    static let presentationArgument = "-JiraBarPresentation"
    static let appearanceArgument = "-JiraBarAppearance"
    /// `EX_USAGE`.
    static let unknownFixtureExitStatus: Int32 = 64

    var fixture: PreviewFixture
    var presentation: Presentation = .popover
    var appearance: Appearance?

    /// `nil` when no `-JiraBarFixture` argument is present: the app behaves as it does today.
    static func parse(_ arguments: [String]) -> Command? {
        guard let index = arguments.firstIndex(of: fixtureArgument) else { return nil }
        let name = value(after: index, in: arguments) ?? ""
        if name == "list" { return .list }
        guard let fixture = PreviewFixture(rawValue: name) else { return .unknown(name) }

        var options = FixtureLaunchOptions(fixture: fixture)
        if let presentation = arguments.firstIndex(of: presentationArgument).flatMap({ value(after: $0, in: arguments) }) {
            options.presentation = Presentation(rawValue: presentation) ?? .popover
        }
        if let appearance = arguments.firstIndex(of: appearanceArgument).flatMap({ value(after: $0, in: arguments) }) {
            options.appearance = Appearance(rawValue: appearance)
        }
        return .run(options)
    }

    /// Every fixture name, one per line.
    static var catalogueListing: String {
        PreviewFixture.allCases.map(\.rawValue).joined(separator: "\n") + "\n"
    }

    private static func value(after index: Int, in arguments: [String]) -> String? {
        let next = arguments.index(after: index)
        guard next < arguments.endIndex else { return nil }
        let value = arguments[next]
        return value.hasPrefix("-") ? nil : value
    }
}
#endif
