import Foundation

/// The "Start from" presets (OD-Q3, OD-Q10, §2.3): each is a complete builder state.
enum QueryPreset: String, Hashable, Sendable, CaseIterable, Identifiable {
    case myOpenIssues
    case reportedByMe
    case watching
    case recentlyUpdated

    var id: Self { self }

    var name: String {
        switch self {
        case .myOpenIssues: "My open issues"
        case .reportedByMe: "Reported by me"
        case .watching: "Watching"
        case .recentlyUpdated: "Recently updated"
        }
    }

    var filter: IssueFilter {
        switch self {
        case .myOpenIssues:
            .defaults
        case .reportedByMe:
            IssueFilter(assignee: .anyone, status: .unresolved, reportedByMe: true)
        case .watching:
            IssueFilter(assignee: .anyone, status: .unresolved, watching: true)
        case .recentlyUpdated:
            IssueFilter(assignee: .me, status: .any, updatedInLast7Days: true)
        }
    }

    /// The preset the state equals exactly, or `nil` ("Custom", or a saved filter).
    static func matching(_ filter: IssueFilter) -> QueryPreset? {
        allCases.first { $0.filter == filter }
    }
}

/// What "Start from" shows for a builder state (§2.3 "Start from" selection).
enum StartFromSelection: Hashable, Sendable {
    case preset(QueryPreset)
    case savedFilter(Int)
    case custom

    init(_ filter: IssueFilter?) {
        guard let filter else { self = .custom; return }
        if let preset = QueryPreset.matching(filter) {
            self = .preset(preset)
        } else if let id = filter.savedFilterID, filter == .savedFilter(id) {
            self = .savedFilter(id)
        } else {
            self = .custom
        }
    }

    /// The name a receipt or E2 uses: a preset's or saved filter's name; `nil` for Custom.
    func name(savedFilterNames: [Int: String]) -> String? {
        switch self {
        case .preset(let preset): preset.name
        case .savedFilter(let id): savedFilterNames[id] ?? SettingsCopy.savedFilterFallback(id)
        case .custom: nil
        }
    }
}
