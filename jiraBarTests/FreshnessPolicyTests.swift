import Foundation
import Testing

struct FreshnessPolicyTests {
    private let now = Date(timeIntervalSince1970: 1_797_931_800)

    @Test(arguments: [
        (1, 600.0),
        (5, 600.0),
        (30, 3600.0),
        (1440, 172_800.0),
    ])
    func budgetIsTwiceTheIntervalButAtLeastTenMinutes(minutes: Int, budget: TimeInterval) {
        #expect(FreshnessPolicy.budget(refreshMinutes: minutes) == budget)
    }

    @Test(arguments: [1, 5, 30, 1440])
    func freshOneSecondBeforeTheBudgetAndStaleAtIt(minutes: Int) {
        let budget = FreshnessPolicy.budget(refreshMinutes: minutes)
        let justInside = FreshnessPolicy.evaluate(fetchedAt: now.addingTimeInterval(-(budget - 1)), now: now, refreshMinutes: minutes)
        let atBudget = FreshnessPolicy.evaluate(fetchedAt: now.addingTimeInterval(-budget), now: now, refreshMinutes: minutes)
        #expect(justInside == .fresh(age: budget - 1))
        #expect(atBudget == .stale(age: budget))
    }

    @Test func clampedIntervalsKeepTheMinimumBudget() {
        #expect(FreshnessPolicy.budget(refreshMinutes: 0) == 600)
        #expect(FreshnessPolicy.budget(refreshMinutes: 100_000) == 172_800)
    }

    @Test func futureFetchTimeIsFreshAndJustNow() {
        let result = FreshnessPolicy.evaluate(fetchedAt: now.addingTimeInterval(120), now: now, refreshMinutes: 5)
        #expect(result == .fresh(age: 0))
        #expect(result.isStale == false)
    }
}
