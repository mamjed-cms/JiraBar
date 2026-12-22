import Testing

@Suite struct VersionComparatorTests {
    @Test(arguments: [
        ("v1.4", "1.3"), ("1.3.1", "1.3"), ("V2.0", "1.9.9"), ("v1.10", "1.9"), ("1.2.0.1", "1.2"),
    ])
    func newer(latest: String, current: String) {
        #expect(VersionComparator.isNewer(latestTag: latest, than: current))
    }

    @Test(arguments: [
        ("1.2", "1.2.0"), ("v1.2.0", "1.2"), ("1.3", "1.3"), ("1.2", "1.3"), ("v1.9", "1.10"), ("0.9", "1.0"),
    ])
    func notNewer(latest: String, current: String) {
        #expect(!VersionComparator.isNewer(latestTag: latest, than: current))
    }

    @Test(arguments: ["", "v", "vv1.2", "1..2", "1.2.", "1.2-beta", "latest", "1.x", "-1.2", "1.2 "])
    func malformedLatestIsNeverNewer(latest: String) {
        #expect(!VersionComparator.isNewer(latestTag: latest, than: "1.0"))
    }

    @Test func malformedCurrentIsNeverOlder() {
        #expect(!VersionComparator.isNewer(latestTag: "9.9", than: "garbage"))
    }

    @Test func onlyLeadingVIsStripped() {
        #expect(VersionComparator.components("v1.2") == [1, 2])
        #expect(VersionComparator.components("1v.2") == nil)
    }
}
