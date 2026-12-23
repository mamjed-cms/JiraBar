import Foundation

/// Fixed clock, locale and saved settings for the Settings status block tests.
enum SummaryFixture {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    static let format: SettingsFormat = {
        var calendar = Calendar(identifier: .gregorian)
        let utc = TimeZone(identifier: "UTC") ?? .gmt
        calendar.timeZone = utc
        return SettingsFormat(locale: Locale(identifier: "en_US"), calendar: calendar, timeZone: utc)
    }()

    static let cloud = SavedSettings(
        instance: .cloud, serverAuth: .pat, orgName: "acme", jiraHost: "https://jira.example.com",
        cloudUsername: "dev@example.com", serverUsername: "", cloudToken: "cloud-secret", serverToken: ""
    )

    static let server = SavedSettings(
        instance: .server, serverAuth: .pat, orgName: "", jiraHost: "https://jira.company.com",
        cloudUsername: "", serverUsername: "", cloudToken: "", serverToken: "server-secret"
    )

    /// Trusted at launch; one refresh of the default query two minutes ago returned 12 issues.
    static func inputs(saved: SavedSettings = cloud, query: String = DefaultQuery.myOpenIssues) -> ConnectionInputs {
        var sync = SyncRecord()
        sync.recordSuccess(key: saved.key, query: query, at: now.addingTimeInterval(-120), count: 12, isCapped: false, limit: 10)
        return ConnectionInputs(
            instance: saved.instance,
            authKind: saved.authKind,
            configuration: saved.configuration,
            siteIsValid: saved.siteIsValid,
            gate: ConnectionGate(launchKey: saved.key),
            sync: sync,
            effectiveQuery: query,
            now: now,
            refreshMinutes: 5
        )
    }

    static func summary(
        saved: SavedSettings = cloud,
        syncedQueryName: String? = nil,
        queryIsAsWritten: Bool = false,
        _ change: (inout ConnectionInputs) -> Void = { _ in }
    ) -> SettingsSummary {
        var inputs = inputs(saved: saved)
        change(&inputs)
        return SettingsSummary(
            inputs: inputs,
            siteHost: saved.endpoints.host,
            siteURL: saved.siteURL,
            syncedQueryName: syncedQueryName,
            queryIsAsWritten: queryIsAsWritten,
            format: format
        )
    }
}
