import Foundation

// Lists Settings loads from Jira (settings DESIGN §2.4, P21 to P25). Foundation-only, Codable.

/// A project (`/project/search` values on Cloud, `/project` on Server).
struct JiraProjectDto: Codable, Hashable, Sendable {
    var id: String
    var key: String
    var name: String?
}

/// Cloud `GET /rest/api/3/project/search` (P21).
struct JiraProjectPage: Codable, Hashable, Sendable {
    var values: [JiraProjectDto]
    var isLast: Bool?
    var total: Int?
}

/// An issue type or a priority.
struct JiraNamedDto: Codable, Hashable, Sendable {
    var id: String
    var name: String
}

/// Cloud `GET /rest/api/3/priority/search` (P23).
struct JiraPriorityPage: Codable, Hashable, Sendable {
    var values: [JiraNamedDto]
    var isLast: Bool?
    var startAt: Int?
    var maxResults: Int?
}

/// A saved filter (`/filter/favourite`, `/filter/{id}`, P25).
struct JiraFilterDto: Codable, Hashable, Sendable {
    var id: String
    var name: String
}

/// A status category (`/statuscategory`, P24). Not requested by Settings today (§2.4); kept for the
/// A39 fallback (DESIGN §12 fix during build 3).
struct JiraStatusCategoryDto: Codable, Hashable, Sendable {
    var id: Int
    var key: String
    var name: String
}

/// A search response read only for its shape (the save check and "Check connection", A13, A36):
/// a login page or other JSON fails to decode and is unreadable (SF-04). Never a count.
struct JiraSearchCheckDto: Decodable, Hashable, Sendable {
    struct AnyIssue: Decodable, Hashable, Sendable {
        init(from decoder: any Decoder) throws {}
    }

    var issues: [AnyIssue]
}

/// `GET /myself`: Cloud's `accountId`, Server's `name` (`menu-bar-popover` §2.5).
struct JiraMyselfDto: Codable, Hashable, Sendable {
    var accountId: String?
    var name: String?
}

extension JiraProjectDto {
    /// The project as a list item: the key is the value written to JQL; a project without a name shows
    /// its key (§3.6 Null).
    var facetItem: FacetItem {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return FacetItem(value: key, name: trimmed.isEmpty ? key : trimmed, detail: key, id: id)
    }
}

extension JiraNamedDto {
    var facetItem: FacetItem { FacetItem(value: name, name: name, id: id) }
}

/// Ordering and de-duplication (§2.4 table).
enum FacetListOrder {
    /// Projects by name.
    static func projects(_ dtos: [JiraProjectDto]) -> [FacetItem] {
        var seen = Set<String>()
        return dtos.map(\.facetItem)
            .filter { seen.insert($0.value.lowercased()).inserted }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Issue types by name, one row per name, case-insensitive (A34).
    static func issueTypes(_ dtos: [JiraNamedDto]) -> [FacetItem] {
        uniqueByName(dtos).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Priorities in Jira's order, one row per name (A34).
    static func priorities(_ dtos: [JiraNamedDto]) -> [FacetItem] {
        uniqueByName(dtos)
    }

    /// Saved filters by name.
    static func filters(_ dtos: [JiraFilterDto]) -> [JiraFilterDto] {
        dtos.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func uniqueByName(_ dtos: [JiraNamedDto]) -> [FacetItem] {
        var seen = Set<String>()
        return dtos.map(\.facetItem).filter { seen.insert($0.name.lowercased()).inserted }
    }

    /// Matches a value read from a query to a loaded item: by key, then name, then id for projects;
    /// by name, then id for the others (§2.4). Comparison is case-insensitive.
    static func match(_ value: String, in items: [FacetItem], kind: FacetKind) -> FacetItem? {
        let lower = value.lowercased()
        if kind == .projects, let byKey = items.first(where: { $0.detail?.lowercased() == lower }) { return byKey }
        if let byName = items.first(where: { $0.name.lowercased() == lower }) { return byName }
        return items.first { $0.id == value }
    }
}
