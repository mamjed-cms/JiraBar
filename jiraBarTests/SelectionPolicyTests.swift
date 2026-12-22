import Testing

struct SelectionPolicyTests {
    // "Needs you": N-1, N-2; "In Progress": P-1, P-2; "To Do": T-1.
    private let rows = ["N-1", "N-2", "P-1", "P-2", "T-1"]

    @Test func defaultIsTheFirstNeedsYouIssue() {
        #expect(SelectionPolicy.defaultSelection(needsYou: ["N-1", "N-2"]) == "N-1")
        #expect(SelectionPolicy.defaultSelection(needsYou: []) == nil)
    }

    @Test func keptWhileStillListed() {
        #expect(SelectionPolicy.afterRefresh(previous: "P-1", oldRows: rows, newRows: rows, defaultSelection: "N-1") == "P-1")
    }

    @Test func selectedRowLeavesMidSection() {
        let next = SelectionPolicy.afterRefresh(previous: "P-1", oldRows: rows, newRows: ["N-1", "N-2", "P-2", "T-1"], defaultSelection: "N-1")
        #expect(next == "P-2")
    }

    @Test func lastRowOfASectionLeavesWhileNeedsYouHasRows() {
        // The next row is across the section boundary.
        let next = SelectionPolicy.afterRefresh(previous: "P-2", oldRows: rows, newRows: ["N-1", "N-2", "P-1", "T-1"], defaultSelection: "N-1")
        #expect(next == "T-1")
    }

    @Test func lastRowOfTheListLeavesSoThePreviousRowIsSelected() {
        let next = SelectionPolicy.afterRefresh(previous: "T-1", oldRows: rows, newRows: ["N-1", "N-2", "P-1", "P-2"], defaultSelection: "N-1")
        #expect(next == "P-2")
    }

    @Test func noRowsRemainSoTheDefaultApplies() {
        #expect(SelectionPolicy.afterRefresh(previous: "N-1", oldRows: rows, newRows: [], defaultSelection: nil) == nil)
    }

    @Test func neverNoneWhileRowsRemain() {
        let replaced = ["X-1", "X-2"]
        for previous in rows {
            let next = SelectionPolicy.afterRefresh(previous: previous, oldRows: rows, newRows: replaced, defaultSelection: nil)
            #expect(next != nil, "selection fell to none after \(previous) left")
        }
    }

    @Test func allClearDefaultStaysWithNothingNeedingYou() {
        #expect(SelectionPolicy.afterRefresh(previous: nil, oldRows: rows, newRows: rows, defaultSelection: nil) == nil)
    }

    @Test func allClearGivesWayWhenSomethingStartsToNeedYou() {
        #expect(SelectionPolicy.afterRefresh(previous: nil, oldRows: rows, newRows: rows, defaultSelection: "N-1") == "N-1")
    }

    @Test func afterRemoval() {
        #expect(SelectionPolicy.afterRemoval(of: "N-2", rows: rows) == "P-1")
        #expect(SelectionPolicy.afterRemoval(of: "T-1", rows: rows) == "P-2")
        #expect(SelectionPolicy.afterRemoval(of: "only", rows: ["only"]) == nil)
    }
}
