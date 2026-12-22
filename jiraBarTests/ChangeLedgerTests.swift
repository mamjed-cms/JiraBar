import Foundation
import Testing

struct ChangeLedgerTests {
    private let closedAt = Date(timeIntervalSince1970: 1_797_900_000)

    private func issue(_ key: String, updatedAfterClose seconds: TimeInterval?) -> IssueRecord {
        TestIssues.issue(key, updated: seconds.map { closedAt.addingTimeInterval($0) })
    }

    @Test func firstRunShowsNoMarkers() {
        let markers = ChangeLedger.markers(current: [issue("A-1", updatedAfterClose: 60)], baseline: nil, selfTouched: [])
        #expect(markers.isEmpty)
    }

    @Test func newAndChangedAgainstTheBaseline() {
        let baseline = ChangeBaseline(issues: [issue("A-1", updatedAfterClose: 0), issue("A-2", updatedAfterClose: 0)])
        let current = [issue("A-1", updatedAfterClose: 0), issue("A-2", updatedAfterClose: 300), issue("A-3", updatedAfterClose: 0)]
        let markers = ChangeLedger.markers(current: current, baseline: baseline, selfTouched: [])
        #expect(markers == ["A-2": .changed, "A-3": .new])
    }

    @Test func ownEditAfterOpenInJiraIsNotChanged() {
        let baseline = ChangeBaseline(issues: [issue("A-1", updatedAfterClose: 0), issue("A-2", updatedAfterClose: 0)])
        // A-1 was opened in Jira and then edited by the developer; A-2 was edited by a colleague.
        let current = [issue("A-1", updatedAfterClose: 600), issue("A-2", updatedAfterClose: 600)]
        let markers = ChangeLedger.markers(current: current, baseline: baseline, selfTouched: ["A-1"])
        #expect(markers == ["A-2": .changed])
    }

    @Test func rebaselineTakesTheLatestFetchedTime() {
        let baseline = ChangeBaseline(issues: [issue("A-1", updatedAfterClose: 0)])
        let latest = issue("A-1", updatedAfterClose: 900)
        let rebased = ChangeLedger.rebaseline(baseline, selfTouched: ["A-1"], latest: [latest])
        #expect(rebased.updatedByKey["A-1"] == latest.updated)
    }

    @Test func missingUpdatedTimeIsNeverChanged() {
        let baseline = ChangeBaseline(issues: [issue("A-1", updatedAfterClose: nil)])
        let markers = ChangeLedger.markers(current: [issue("A-1", updatedAfterClose: nil)], baseline: baseline, selfTouched: [])
        #expect(markers.isEmpty)
    }
}
