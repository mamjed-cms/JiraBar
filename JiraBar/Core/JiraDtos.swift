import Foundation
//
// MARK: issues
//
struct JiraResponse: Codable {
    /// Present in Jira Cloud responses only; absent in Server/Data Center.
    var isLast: Bool?
    /// Present in Jira Cloud responses when more pages exist.
    var nextPageToken: String?
    /// Present in Server/Data Center responses: total number of matching issues.
    var total: Int?
    var issues: [Issue]?
}

struct Issue: Codable {
    var key: String
    var fields: Fields
    /// Present when the search is requested with `expand=transitions`.
    var transitions: [Transition]?
    
    enum CodingKeys: String, CodingKey {
        case key
        case fields
        case transitions
    }
}

struct Fields: Codable {
    var summary: String
    var status: IssueStatus
    var issuetype: IssueType
    var project: Project
    var assignee: User?
    /// `priority.name` drives the ranking (§2.5); absent when the instance has no priority field.
    var priority: NamedValue?
    /// `yyyy-MM-dd`, a local calendar day.
    var duedate: String?
    /// Last changed in Jira (R1), `yyyy-MM-dd'T'HH:mm:ss.SSSZ`.
    var updated: String?
    
    enum CodingKeys: String, CodingKey {
        case summary
        case status
        case issuetype
        case project
        case assignee
        case priority
        case duedate
        case updated
    }
}

/// A Jira object read for its name only, such as `priority`.
struct NamedValue: Codable {
    var name: String?
}

/// `status.statusCategory`: its `key` is `new`, `indeterminate` or `done`.
struct StatusCategory: Codable {
    var key: String?
}

struct IssueStatus: Codable {
    var name: String
    var iconUrl: URL?
    var statusCategory: StatusCategory?
    
    enum CodingKeys: String, CodingKey {
        case name
        case iconUrl
        case statusCategory
    }
}

struct IssueType: Codable {
    var name: String
    
    enum CodingKeys: String, CodingKey {
        case name
    }
}

struct Project: Codable {
    var name: String
    
    enum CodingKeys: String, CodingKey {
        case name
    }
}

struct User: Codable {
    /// Server/Data Center username.
    var name: String?
    var displayName: String
    /// Cloud account identifier (P18).
    var accountId: String?
    
    enum CodingKeys: String, CodingKey {
        case name
        case displayName
        case accountId
    }
}

/// `GET /rest/api/3/myself` (Cloud, `accountId`) or `GET /rest/api/2/myself` (Server, `name`).
struct JiraMyself: Codable {
    var accountId: String?
    var name: String?
}

//
// MARK: transitions
//
struct Transition: Codable {
    var name: String
    var id: String
    /// The status the transition leads to (P17), from the same `expand=transitions` payload.
    var to: TransitionTarget?
    
    enum CodingKeys: String, CodingKey {
        case name
        case id
        case to
    }
}

struct TransitionTarget: Codable {
    var name: String?
    var statusCategory: StatusCategory?
}

//
// MARK: errors
//
/// Jira's error body (P15, P16, P17): `errorMessages` for request-level problems, `errors` per field.
struct JiraErrorBody: Codable {
    var errorMessages: [String]?
    var errors: [String: String]?

    enum CodingKeys: String, CodingKey {
        case errorMessages
        case errors
    }

    /// `nil` when the body is missing or not Jira's error shape.
    static func decode(_ body: Data?) -> JiraErrorBody? {
        guard let body, !body.isEmpty else { return nil }
        return try? JSONDecoder().decode(JiraErrorBody.self, from: body)
    }

    /// Jira's first non-empty `errorMessages` line.
    var firstMessage: String? {
        errorMessages?
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    var hasFieldErrors: Bool { !(errors ?? [:]).isEmpty }
}
