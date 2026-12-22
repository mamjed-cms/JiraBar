import Testing

@Suite struct RefreshIntervalTests {
    @Test(arguments: [(1, 60.0), (5, 300.0), (30, 1800.0)])
    func convertsMinutes(minutes: Int, seconds: Double) {
        #expect(RefreshInterval.seconds(forMinutes: minutes) == seconds)
    }

    @Test(arguments: [0, -1, -100, Int.min / 120])
    func clampsToOneMinute(minutes: Int) {
        #expect(RefreshInterval.seconds(forMinutes: minutes) == 60)
    }
}
