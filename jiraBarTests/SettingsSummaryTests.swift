import Foundation
import Testing

/// Settings DESIGN §6.2, SS-01 to SS-11: the status block, by precedence, with a fixed clock.
@Suite struct SettingsSummaryTests {
    let now = SummaryFixture.now
    let watching = IssueFilterJQL.text(QueryPreset.watching.filter)

    @Test("SS-01 after a query change, E2 says the change applies at the next refresh")
    func changesPending() {
        let summary = SummaryFixture.summary {
            $0.effectiveQuery = watching
            $0.lastQueryCheck = QueryCheckResult(key: $0.gate.currentKey, query: watching, at: now, failure: nil)
        }
        #expect(summary.block.headline.text == "Connected to acme.atlassian.net")
        #expect(summary.block.detail.hasPrefix("Your changes apply at the next refresh · updated "))
        #expect(!summary.block.detail.contains("12"))
        #expect(!summary.block.detail.contains("Watching"))
    }

    @Test("SS-02 a refresh with the stored query that returns nothing names the synced query")
    func noIssuesMatch() {
        let summary = SummaryFixture.summary(syncedQueryName: "Watching") {
            $0.effectiveQuery = watching
            $0.sync.recordSuccess(key: $0.gate.currentKey, query: watching, at: now, count: 0, isCapped: false, limit: 10)
        }
        #expect(summary.block.detail == "No issues match “Watching” · updated just now")
    }

    @Test("SS-03 a snapshot from the cache has no lead")
    func cachedSnapshot() {
        let summary = SummaryFixture.summary { $0.sync.syncedQuery = nil }
        #expect(summary.block.detail.hasPrefix("Updated "))
    }

    @Test("SS-04 a preset chosen without a refresh never lends its name")
    func presetWithoutRefresh() {
        let custom = "project = ABC ORDER BY updated DESC"
        let summary = SummaryFixture.summary {
            $0.sync.recordSuccess(key: $0.gate.currentKey, query: custom, at: now, count: 0, isCapped: false, limit: 10)
            $0.effectiveQuery = watching
        }
        #expect(summary.block.detail.hasPrefix("Your changes apply at the next refresh · "))
        #expect(!summary.block.detail.contains("Watching"))
    }

    @Test("SS-05 query rejected beats offline within budget")
    func queryRejectedBeatsOffline() {
        let summary = SummaryFixture.summary {
            $0.lastQueryCheck = QueryCheckResult(key: $0.gate.currentKey, query: $0.effectiveQuery, at: now.addingTimeInterval(-60),
                                                 failure: .queryRejected(["Field 'x' does not exist."]))
            $0.sync.recordFailure(.offline, key: $0.gate.currentKey, query: $0.effectiveQuery, at: now)
        }
        #expect(summary.state == .queryRejected(["Field 'x' does not exist."]))
        #expect(summary.block.links == [.init(title: "Edit query", field: .issues)])
        #expect(summary.block.isRed)
    }

    @Test("SS-05 account not confirmed keeps the capped line")
    func accountNotConfirmedAndCapped() {
        let summary = SummaryFixture.summary {
            $0.sync.recordSuccess(key: $0.gate.currentKey, query: $0.effectiveQuery, at: now.addingTimeInterval(-60), count: 10, isCapped: true, limit: 10)
            $0.lastCheck = CheckResult(key: $0.gate.currentKey, query: $0.effectiveQuery, at: now, outcome: .connected(.notConfirmed(serverTokenWithoutUsername: false)))
        }
        #expect(summary.state == .accountNotConfirmed(serverTokenWithoutUsername: false))
        #expect(summary.cappedInline?.text == "More issues match than JiraBar shows. Raise the limit to see more.")
        #expect(summary.block.detail.hasPrefix("Showing the first 10 issues · updated "))
    }

    @Test("SS-05 an old rejection is cleared by a saved token change")
    func tokenChangeClearsRejection() {
        let summary = SummaryFixture.summary {
            $0.lastCheck = CheckResult(key: $0.gate.currentKey, query: $0.effectiveQuery, at: now, outcome: .failed(.signInRejected(.unauthorized)))
            var changed = SummaryFixture.cloud
            changed.cloudToken = "new-secret"
            $0.gate.configurationChanged(to: changed.key)
        }
        #expect(summary.state == .notCheckedYet)
        #expect(summary.block.headline.text == "Not checked yet")
        #expect(summary.block.detail.hasPrefix("Check the connection to use these settings · updated "))
    }

    @Test("SS-05 a 429 past the budget is failed past budget")
    func rateLimitedPastBudget() {
        let retry = now.addingTimeInterval(30)
        let summary = SummaryFixture.summary {
            $0.sync.recordSuccess(key: $0.gate.currentKey, query: $0.effectiveQuery, at: now.addingTimeInterval(-3600), count: 3, isCapped: false, limit: 10)
            $0.sync.recordFailure(.rateLimited(retryAt: retry), key: $0.gate.currentKey, query: $0.effectiveQuery, at: now)
        }
        #expect(summary.state == .failedPastBudget(.rateLimited(retryAt: retry)))
        #expect(summary.block.headline.text == "Jira asked JiraBar to slow down")
        #expect(summary.block.detail.hasPrefix("Trying again at \(SummaryFixture.format.time(retry)) · updated "))
        #expect(!summary.block.isRed)
    }

    @Test("SS-05 not set up beats offline")
    func notSetUpBeatsOffline() {
        var saved = SummaryFixture.cloud
        saved.cloudToken = ""
        let summary = SummaryFixture.summary(saved: saved) {
            $0.sync.recordFailure(.offline, key: saved.key, query: $0.effectiveQuery, at: now)
        }
        #expect(summary.state == .notSetUp([.credential]))
        #expect(summary.block.headline.text == "Not connected yet")
        #expect(summary.block.detail == "Add your email and API token below.")
        #expect(summary.block.links == [.init(title: "Edit sign-in", field: .email)])
    }

    @Test("SS-06 E2 ends with the freshness term in every state but Not set up")
    func freshnessEverywhere() {
        let key = SummaryFixture.cloud.key
        let changes: [(inout ConnectionInputs) -> Void] = [
            { $0.isChecking = true },
            { $0.lastCheck = CheckResult(key: key, query: $0.effectiveQuery, at: now, outcome: .failed(.signInRejected(.unauthorized))) },
            { $0.lastCheck = CheckResult(key: key, query: $0.effectiveQuery, at: now, outcome: .failed(.queryRejected(["x"]))) },
            { $0.siteIsValid = false },
            { $0.lastCheck = CheckResult(key: key, query: $0.effectiveQuery, at: now, outcome: .connected(.notConfirmed(serverTokenWithoutUsername: true))) },
            { var other = SummaryFixture.cloud; other.cloudUsername = "x"; $0.gate.configurationChanged(to: other.key) },
            { $0.sync.recordFailure(.offline, key: key, query: $0.effectiveQuery, at: now) },
            { $0.sync.recordFailure(.unreachable, key: key, query: $0.effectiveQuery, at: now) },
            { $0.sync.recordFailure(.serverError(502), key: key, query: $0.effectiveQuery, at: now) },
            { $0.now = $0.now.addingTimeInterval(7200) },
            { _ in },
            { $0.sync.isRefreshing = true },
        ]
        for change in changes {
            var inputs = SummaryFixture.inputs()
            change(&inputs)
            let summary = SettingsSummary(inputs: inputs, siteHost: "acme.atlassian.net", siteURL: nil,
                                          syncedQueryName: nil, queryIsAsWritten: false, format: SummaryFixture.format)
            let detail = summary.block.detail
            #expect(detail.hasPrefix("Updated ") || detail.contains(" · updated "), "\(summary.state): \(detail)")
        }
        var neverUpdated = SummaryFixture.inputs()
        neverUpdated.sync = SyncRecord()
        let summary = SettingsSummary(inputs: neverUpdated, siteHost: "acme.atlassian.net", siteURL: nil,
                                      syncedQueryName: nil, queryIsAsWritten: false, format: SummaryFixture.format)
        #expect(summary.block.detail == "Not updated yet")

        let checked = SummaryFixture.summary {
            $0.lastCheck = CheckResult(key: key, query: $0.effectiveQuery, at: now, outcome: .failed(.offline))
        }
        #expect(checked.checkedLine == "Checked \(SummaryFixture.format.time(now))")
    }

    @Test("SS-07 announcements are made once, when a message first appears")
    func announcements() {
        typealias A = SettingsSummary.Announcements
        let quiet = A(headline: "Connected to acme.atlassian.net")
        #expect(SettingsSummary.announcement(from: quiet, to: quiet) == nil)

        let needsFilter = A(headline: quiet.headline, needsFilter: true)
        #expect(SettingsSummary.announcement(from: quiet, to: needsFilter) == "Choose at least one filter. Not saved.")
        #expect(SettingsSummary.announcement(from: needsFilter, to: needsFilter) == nil)

        let limit = A(headline: quiet.headline, limitInvalid: true)
        #expect(SettingsSummary.announcement(from: quiet, to: limit) == "Enter a whole number of 1 or more.")

        let keychain = A(headline: quiet.headline, keychainFailed: SettingsCopy.keychainWriteFailed(.cloudToken))
        #expect(SettingsSummary.announcement(from: quiet, to: keychain)
            == "Couldn't save the email and API token to your Keychain. Try again.")

        // The site saved, by Return or by leaving the field (OD-Q15), turns E1 to Site invalid.
        var invalid = SummaryFixture.inputs()
        invalid.siteIsValid = false
        let cloudInvalid = SettingsSummary(inputs: invalid, siteHost: nil, siteURL: nil, syncedQueryName: nil,
                                           queryIsAsWritten: false, format: SummaryFixture.format)
        #expect(SettingsSummary.announcement(from: quiet, to: A(headline: cloudInvalid.announcedHeadline))
            == "The site name isn't valid.")
        var serverInvalid = SummaryFixture.inputs(saved: SummaryFixture.server)
        serverInvalid.siteIsValid = false
        let server = SettingsSummary(inputs: serverInvalid, siteHost: nil, siteURL: nil, syncedQueryName: nil,
                                     queryIsAsWritten: false, format: SummaryFixture.format)
        #expect(SettingsSummary.announcement(from: quiet, to: A(headline: server.announcedHeadline))
            == "The Jira URL isn't valid.")

        let rejected = A(headline: quiet.headline, saveCheck: QueryReceipt.checkAnnouncement(.rejected(["First.", "Second.", "Third."])))
        #expect(SettingsSummary.announcement(from: quiet, to: rejected) == "Jira didn't accept this query: First. 2 more messages.")
        #expect(SettingsSummary.announcement(from: rejected, to: rejected) == nil)

        // Leaving an edited site field saves it (OD-Q15); the result is announced through E1.
        let notChecked = A(headline: SettingsCopy.notCheckedYet)
        #expect(SettingsSummary.announcement(from: quiet, to: notChecked) == "Not checked yet.")
    }

    @Test("SS-08 after a changed Server URL, a failed check shows its cause, never Not checked yet",
          arguments: [CheckFailure.unreachable, .serverError(503), .rateLimited(retryAt: SummaryFixture.now.addingTimeInterval(30)), .unreadable])
    func failedCheckAfterChange(failure: CheckFailure) {
        var changed = SummaryFixture.server
        changed.jiraHost = "https://jira.co"
        var gate = ConnectionGate(launchKey: SummaryFixture.server.key)
        gate.configurationChanged(to: changed.key)
        #expect(FacetListState.gated(saved: changed, gate: gate) == .waitingForCheck)
        gate.recordAttempt(with: changed.key)

        let summary = SummaryFixture.summary(saved: changed) {
            $0.gate = gate
            $0.lastCheck = CheckResult(key: changed.key, query: $0.effectiveQuery, at: now, outcome: .failed(failure))
        }
        #expect(summary.state != .notCheckedYet)
        let expected = switch failure {
        case .unreachable: "Can't reach jira.co"
        case .serverError: "Jira had a problem (503)"
        case .rateLimited: "Jira asked JiraBar to slow down"
        default: "Jira sent a response JiraBar couldn't read"
        }
        #expect(summary.block.headline.text == expected)
        if case .rateLimited(let retryAt) = failure {
            #expect(summary.block.detail.hasPrefix("Trying again at \(SummaryFixture.format.time(retryAt))"))
        }
        #expect(FacetListState.gated(saved: changed, gate: gate) == .waitingForCheck)
        #expect(FacetListState.waitingForCheck.message(.projects, site: "jira.co", format: SummaryFixture.format)
            == "Projects load once the connection works.")
    }

    @Test("SS-09 launching offline with unchanged settings is trusted and offline")
    func launchOffline() {
        let saved = SummaryFixture.cloud
        let gate = ConnectionGate(launchKey: saved.key)
        #expect(gate.isChecked)
        let summary = SummaryFixture.summary {
            $0.sync.syncedQuery = nil
            $0.sync.recordFailure(.offline, key: saved.key, query: $0.effectiveQuery, at: now)
        }
        #expect(summary.block.headline.text == "You're offline")
        #expect(FacetListState.gated(saved: saved, gate: gate) == nil)
        #expect(FacetListState(failure: .offline).message(.projects, site: "acme.atlassian.net", format: SummaryFixture.format)
            == "You're offline. The list loads when you're back online.")
    }

    @Test("SS-10 a long Server host is the host only, middle-truncated, with the full URL kept")
    func longHost() {
        let host = "jira-" + String(repeating: "a", count: 43) + ".example.com"
        #expect(host.count == 60)
        var saved = SummaryFixture.server
        saved.jiraHost = "https://\(host)/jira"
        let summary = SummaryFixture.summary(saved: saved)
        let site = summary.block.headline.site
        #expect(site == SettingsCopy.middleTruncated(host))
        #expect(site?.contains("…") == true)
        #expect(site?.contains("/") == false)
        #expect(summary.block.siteURL == "https://\(host)/jira")
        #expect((site?.count ?? 0) <= 40)
    }

    @Test("SS-11 the capped line tells the two causes apart")
    func cappedCauses() {
        let atLimit = SummaryFixture.summary {
            $0.sync.recordSuccess(key: $0.gate.currentKey, query: $0.effectiveQuery, at: now, count: 50, isCapped: true, limit: 50)
        }
        #expect(atLimit.cappedInline?.text == "More issues match than JiraBar shows. Raise the limit to see more.")
        #expect(atLimit.block.detail.hasPrefix("Showing the first 50 issues · "))
        let fewer = SummaryFixture.summary {
            $0.sync.recordSuccess(key: $0.gate.currentKey, query: $0.effectiveQuery, at: now, count: 37, isCapped: true, limit: 50)
        }
        #expect(fewer.cappedInline?.text == "More issues match than JiraBar shows. Jira sent only 37. Narrow the filters to see the rest.")
        #expect(fewer.block.detail.hasPrefix("Showing the first 37 issues · "))
    }

    @Test("Connected shows the count, and red is only for action needed")
    func connected() {
        let summary = SummaryFixture.summary()
        #expect(summary.state == .connected)
        #expect(summary.block.symbol == "checkmark.circle")
        #expect(summary.block.detail.hasPrefix("12 issues · updated "))
        #expect(!summary.block.isRed)
        #expect(summary.block.links.isEmpty)
    }
}
