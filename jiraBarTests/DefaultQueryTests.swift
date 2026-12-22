import Testing

@Suite struct DefaultQueryTests {
    @Test(arguments: ["", " ", "\n\t "])
    func emptyQueryMeansMyOpenIssues(stored: String) {
        #expect(DefaultQuery.effective(stored) == DefaultQuery.myOpenIssues)
    }

    @Test func storedQueryIsSentUnchanged() {
        let stored = "project = ABC ORDER BY created DESC"
        #expect(DefaultQuery.effective(stored) == stored)
    }

    @Test func defaultIsScopedToTheSignedInUser() {
        #expect(DefaultQuery.myOpenIssues.contains("assignee = currentUser()"))
        #expect(DefaultQuery.myOpenIssues.contains("resolution = Unresolved"))
    }
}
