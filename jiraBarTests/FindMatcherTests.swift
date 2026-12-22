import Testing

struct FindMatcherTests {
    private let rows = [
        TestIssues.issue("ABC-123", summary: "Fix login redirect loop after SSO timeout"),
        TestIssues.issue("ABC-1401", summary: "Résumé upload fails on Safari"),
        TestIssues.issue("ABC-1404", summary: "Handle UTF-8 filenames in uploads"),
        TestIssues.issue("OPS-88", summary: "Rotate staging certificates"),
    ]
    private var projectKeys: Set<String> { Set(rows.map(\.projectKey)) }

    private func result(_ text: String) -> FindResult {
        FindMatcher.result(text: text, rows: rows, projectKeys: projectKeys)
    }

    @Test(arguments: [("abc-140", "ABC-140"), (" OPS-88 ", "OPS-88"), ("utf-8", "UTF-8"), ("A_B-1", "A_B-1")])
    func keyShapedText(text: String, key: String) {
        #expect(FindMatcher.keyCandidate(text) == key)
    }

    @Test(arguments: ["login", "abc", "abc-", "-12", "1abc-2", "abc-12x", "abc 12", "été-1"])
    func notKeyShaped(text: String) {
        #expect(FindMatcher.keyCandidate(text) == nil)
    }

    @Test func lowercaseKeyPrefixMatches() {
        #expect(result("abc-14").matches == ["ABC-1401", "ABC-1404"])
    }

    @Test func wordsMatchCaseAndDiacriticInsensitively() {
        #expect(result("resume SAFARI").matches == ["ABC-1401"])
        #expect(result("redirect login").matches == ["ABC-123"])
        #expect(result("redirect banana").matches.isEmpty)
    }

    @Test func exactKeySelectsTheListedIssue() {
        let found = result("abc-123")
        #expect(found.unlistedKey == nil)
        #expect(FindMatcher.selection(for: found) == .issue(key: "ABC-123"))
    }

    @Test func unlistedKeyOfAKnownProjectComesFirstAndIsSelected() {
        // "ABC-140" equals no listed key, though listed keys start with it.
        let found = result("ABC-140")
        #expect(found.matches == ["ABC-1401", "ABC-1404"])
        #expect(found.unlistedKey == "ABC-140")
        #expect(found.unlistedKeyFirst)
        #expect(FindMatcher.selection(for: found) == .unlistedKey("ABC-140"))
    }

    @Test func keyShapedWordOfAnUnknownProjectPrefersTheTitleMatch() {
        let found = result("utf-8")
        #expect(found.matches == ["ABC-1404"])
        #expect(found.unlistedKey == "UTF-8")
        #expect(found.unlistedKeyFirst == false)
        #expect(FindMatcher.selection(for: found) == .issue(key: "ABC-1404"))
    }

    @Test func unknownProjectKeyWithNoMatchSelectsTheKeyRow() {
        #expect(FindMatcher.selection(for: result("ZZZ-9")) == .unlistedKey("ZZZ-9"))
    }

    @Test func noMatchSelectsNothing() {
        let found = result("zebra")
        #expect(found.isEmpty)
        #expect(FindMatcher.selection(for: found) == .none)
    }

    @Test func whileLoadingOnlyKeysCanBeOpened() {
        let key = FindMatcher.result(text: "ABC-140", rows: [], projectKeys: [])
        #expect(FindMatcher.selection(for: key) == .unlistedKey("ABC-140"))
        let words = FindMatcher.result(text: "login", rows: [], projectKeys: [])
        #expect(FindMatcher.selection(for: words) == .none)
    }

    @Test func refreshKeepsAVisibleSelectionElseFallsBack() {
        let found = result("abc-14")
        #expect(FindMatcher.selectionAfterRefresh(previous: .issue(key: "ABC-1404"), result: found) == .issue(key: "ABC-1404"))
        #expect(FindMatcher.selectionAfterRefresh(previous: .issue(key: "ABC-999"), result: found) == .issue(key: "ABC-1401"))
        #expect(FindMatcher.selectionAfterRefresh(previous: .issue(key: "ABC-1"), result: result("zzz-1")) == .unlistedKey("ZZZ-1"))
    }

    @Test func restoreOnClear() {
        let listed = rows.map(\.key)
        #expect(FindMatcher.restoreOnClear(beforeFind: "OPS-88", listedKeys: listed, defaultSelection: "ABC-123") == "OPS-88")
        #expect(FindMatcher.restoreOnClear(beforeFind: "GONE-1", listedKeys: listed, defaultSelection: "ABC-123") == "ABC-123")
        #expect(FindMatcher.restoreOnClear(beforeFind: nil, listedKeys: listed, defaultSelection: nil) == nil)
    }
}
