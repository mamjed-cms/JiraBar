import Testing

struct FixtureLaunchOptionsTests {
    private let app = "/Applications/jiraBar.app/Contents/MacOS/jiraBar"

    @Test func noFixtureArgumentMeansNormalLaunch() {
        #expect(FixtureLaunchOptions.parse([app]) == nil)
        #expect(FixtureLaunchOptions.parse([app, "-JiraBarPresentation", "panel"]) == nil)
        #expect(FixtureLaunchOptions.parse([app, "-NSDocumentRevisionsDebugMode", "YES"]) == nil)
    }

    @Test func list() {
        #expect(FixtureLaunchOptions.parse([app, "-JiraBarFixture", "list"]) == .list)
    }

    @Test func knownFixtureRunsAsAPopover() {
        let command = FixtureLaunchOptions.parse([app, "-JiraBarFixture", "exceptions"])
        #expect(command == .run(FixtureLaunchOptions(fixture: .exceptions, presentation: .popover, appearance: nil)))
    }

    @Test func presentationAndAppearance() {
        let command = FixtureLaunchOptions.parse([
            app, "-JiraBarAppearance", "dark", "-JiraBarFixture", "allClear", "-JiraBarPresentation", "panel",
        ])
        #expect(command == .run(FixtureLaunchOptions(fixture: .allClear, presentation: .panel, appearance: .dark)))
    }

    @Test func unrecognisedPresentationAndAppearanceFallBack() {
        let command = FixtureLaunchOptions.parse([
            app, "-JiraBarFixture", "stale", "-JiraBarPresentation", "window", "-JiraBarAppearance", "sepia",
        ])
        #expect(command == .run(FixtureLaunchOptions(fixture: .stale, presentation: .popover, appearance: nil)))
    }

    @Test(arguments: ["nope", "Exceptions", ""])
    func unknownNameIsReported(name: String) {
        #expect(FixtureLaunchOptions.parse([app, "-JiraBarFixture", name]) == .unknown(name))
    }

    @Test func missingNameIsUnknown() {
        #expect(FixtureLaunchOptions.parse([app, "-JiraBarFixture"]) == .unknown(""))
        #expect(FixtureLaunchOptions.parse([app, "-JiraBarFixture", "-JiraBarPresentation", "panel"]) == .unknown(""))
    }

    @Test func unknownExitStatusIsUsage() {
        #expect(FixtureLaunchOptions.unknownFixtureExitStatus == 64)
    }

    @Test func listingPrintsEveryNameOnePerLine() {
        let lines = FixtureLaunchOptions.catalogueListing.split(separator: "\n").map(String.init)
        #expect(lines == PreviewFixture.allCases.map(\.rawValue))
        #expect(lines.allSatisfy { PreviewFixture(rawValue: $0) != nil })
    }
}
