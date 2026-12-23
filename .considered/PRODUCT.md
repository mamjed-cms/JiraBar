# Product context

Captured by `init`. Product-level context shared by all surfaces. Surface reasoning lives in each `FRAME.md`.

**Status:** current
**Workspace root:** `.`
**Updated:** 2026-12-22
**Evidence checked:** `AGENTS.md`, `JiraBar/AppDelegate.swift`, `JiraBar/Jira/JiraClient.swift`, `JiraBar/Core/*.swift`, `JiraBar/Views/PreferencesView.swift`, `JiraBar/Views/AboutView.swift`, `JiraBar/Extensions/DefaultsExtensions.swift`, `JiraBar/JiraBar.entitlements`, git log of `feature/modernize`, owner handoff (owner decisions and owner quality brief, 2026-12-22), Atlassian's published REST OpenAPI specifications (Jira Cloud platform REST v2 and v3; Jira Software Data Center 12.0.0), read 2026-12-22 for P17 to P19; the Data Center REST v11002 reference, read 2026-12-22 for P20; the Jira Cloud platform REST v3 OpenAPI specification (`https://developer.atlassian.com/cloud/jira/platform/swagger-v3.v3.json`), the Jira Software Data Center 12.0.0 OpenAPI specification (`https://developer.atlassian.com/server/jira/platform/jira_software_dc_12000_swagger.v3.json`), and Atlassian's JQL references for Cloud (support.atlassian.com) and Data Center 12.0 (confluence.atlassian.com), read 2026-12-22 for P21 to P27; Atlassian's rate-limiting guides for Cloud (`https://developer.atlassian.com/cloud/jira/platform/rate-limiting/`) and Data Center (`https://confluence.atlassian.com/adminjiraserver/improving-instance-stability-with-rate-limiting-983794911.html`), read 2026-12-22 for P28. No user research. People claims live only in `.considered/JOBS.md` (`record: hypothesis`).

## Product and delivery

**Product or service:** JiraBar, a native macOS menu bar client for Jira Cloud and Jira Server/Data Center. It polls one JQL search on a timer and shows the matching issues from the menu bar.
**Requested outcome:** a UX redesign proposal (specification only) for the status item plus its compact surface (`menu-bar-popover`) and the settings window (`settings`). No app source changes in this pass.
**Target platform and viewport:** macOS 26.0 minimum. Menu bar agent app (`LSUIElement=YES`, no Dock icon). Compact surface anchored under a status item on any display, including notched laptop displays and secondary displays.
**Source or delivery target:** `JiraBar/` (single Xcode target, Swift 5 language mode, strict concurrency complete). Delivery: `specification-only`.
**Existing system to preserve:** system fonts and semantic colours (`secondaryLabelColor` for secondary text), template Jira status icon (`mark-gradient-white-jira`), `hash` and `project` image assets, SF Symbols on footer actions, pure `Core/` layer with hostless unit tests, closure-based Alamofire networking, Defaults keys in `DefaultsExtensions.swift`, Keychain-only secrets.

## Current behaviour (source facts)

These are the behaviours copy may state today.

| ID | Behaviour | Source |
| --- | --- | --- |
| P1 | One JQL search per refresh. Fields `id,assignee,summary,status,issuetype,project`, `expand=transitions`, `maxResults` (default `"10"`, stored as a string). | `JiraClient.getIssuesByJql` |
| P2 | Refresh runs on a repeating timer (default 5 min, clamped 1 to 1440 min) and fires once at launch and when Preferences closes. | `scheduleRefreshTimer`, `RefreshInterval` |
| P3 | Status item shows the template Jira icon plus a count: the number of returned issues, `N+` when more match than were returned. | `IssueCountTitle` |
| P4 | A failed refresh keeps the last good count and content. Only a first-ever failed load shows the empty `0` state. A result from an older refresh than the newest is dropped. | `refreshMenu`, `refreshGeneration` |
| P5 | Issues are grouped by status name, alphabetical. Row: summary (truncated at 50 chars, tooltip with full text), key, assignee or `Unassigned`, issue type. | `makeMenuItems` |
| P6 | Selecting an issue opens `<base>/browse/<KEY>` in the default browser. | `JiraEndpoints.browseURL` |
| P7 | Each issue offers the workflow transitions Jira returns for it; choosing one POSTs `/rest/api/2/issue/<KEY>/transitions`, then refreshes. Success posts a `JiraBar` notification. | `transitionIssue` |
| P8 | Footer: Refresh, Open Search results (`<base>/issues?jql=`), Create issue (`/secure/CreateIssue!default.jspa`, in browser), Preferences (⌘,), About JiraBar, Quit; `New version available` last when a newer GitHub release exists. | `makeMenuItems`, `checkForUpdates` |
| P9 | Error notifications are deduplicated per message by `NotificationGate`; a manual Refresh always notifies on failure. Invalid configuration notifies `Invalid Jira configuration`. | `NotificationGate`, `JiraClient` |
| P10 | Preferences: Cloud or Server picker; Cloud email, org name (`https://<org>.atlassian.net`), API token; Server URL, auth type (PAT or username and password), username, token; JQL; max results; refresh rate (1, 5, 10, 15, 30 min); Test button with valid or invalid icon. | `PreferencesView`, `JiraTokenValidator` |
| P11 | Credential check: Cloud `GET /rest/api/3/myself`; Server a one-result v2 search requiring a non-anonymous `X-AUSERNAME`. | `validateCredentials` |
| P12 | Nothing is cached across launches. | handoff, source |
| P13 | Open Preferences or About brings the existing window to the front instead of creating another. | `openPreferencesWindow`, `openAboutWindow` |
| P14 | Tokens and passwords are stored in the Keychain (`jiraToken`, `jiraServerToken`). Auth headers are attached only to URLs built by `JiraEndpoints` for the configured host; a Cloud org name is restricted to letters, digits and hyphens so it cannot redirect requests. | `Keychain.swift`, `JiraEndpoints`, `JiraAuth`, `AGENTS.md` |
| P15 | Jira returns, per issue, the workflow transitions currently available to the requesting user; a transition POST can fail when Jira requires fields on a transition screen (HTTP 400). | Jira REST transitions API; `transitionIssue` posts only `transition.id` |
| P16 | Jira answers a search with an unparseable JQL with HTTP 400 and human-readable `errorMessages`; a rejected credential returns HTTP 401 (403 for some Server setups). JiraBar does not decode either today; Alamofire's validation error is shown. | Jira REST search API; `getIssuesByJql` |
| P17 | Each transition Jira returns carries its target status as `to` (status `name`, `id`, `statusCategory`), in the search's `expand=transitions` payload as well as the transitions endpoint. A transition POST answers 204 on success. Cloud documents 400 (no transition given, no permission to transition, or a field not on the transition screen), 401 (credentials incorrect or missing), 404 (issue not found, or the user cannot view it) and 409 (conflicting update). Data Center 12.0 documents 400 (transition not valid, or no permission), 404 (issue does not exist) and 500 (incorrect transition id). JiraBar decodes only the transition `name` and `id` today. | Cloud v2/v3 `IssueBean.transitions` → `IssueTransition.to` (`StatusDetails`), `POST /rest/api/2/issue/{issueIdOrKey}/transitions`; Data Center 12.0.0 `IssueBean.transitions` → `TransitionBean.to` (`StatusJsonBean`); `JiraDtos.Transition` |
| P18 | On Cloud, `GET /rest/api/3/myself` returns the signed-in user, including `accountId`; issue `assignee` objects carry `accountId`. JiraBar calls `/myself` only as the Cloud credential probe today and decodes no `accountId`. | Cloud v3 `User.accountId`, `UserDetails.accountId`; `validateCredentials` |
| P19 | Data Center documents the `X-AUSERNAME` response header as the username of the authenticated user, or `anonymous`; user objects carry the username as `name`. JiraBar reads the header only in the Server credential check, which avoids `/myself` because it returns 401 on some Server instances with valid PATs (source comment). | Data Center 12.0.0 "Special request and response headers", `UserBean.name`; `validateCredentials` |
| P20 | Data Center documents `GET /rest/api/2/myself` ("Get currently logged user"; "cannot be accessed anonymously"), returning a `UserBean` with the username as `name`. The Server credential check accepts a successful search that carries no `X-AUSERNAME` header (`completion(true)`), and the Server username is stored as `jiraServerUsername` (used for basic auth only). | Data Center REST v11002 `GET /api/2/myself` (`getUser`), read 2026-12-22; `validateCredentials`; `DefaultsExtensions.swift` |
| P21 | Projects. Cloud `GET /rest/api/3/project/search` returns a paginated list of the projects visible to the user (`isLast`, `values`); `query` matches a literal string against the project `key` or `name`, case-insensitive; `maxResults` is at most 100 (default 50); `orderBy` defaults to `key` and accepts `name`; `keys` takes up to 50 keys; it answers 404 when no project matches the criteria. Data Center `GET /rest/api/2/project` returns every project visible to the logged-in user in one unpaged list (archived projects only with `includeArchived`); `GET /rest/api/2/projects/picker` matches a word prefix of the name or key, returns at most 100, and matches nothing for an empty query. JiraBar calls none of these today. | Cloud v3 OpenAPI `searchProjects` (reference: `https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-projects/`); Data Center 12.0.0 OpenAPI `getAllProjects`, `searchForProjects` (reference: `https://developer.atlassian.com/server/jira/platform/rest/v12000/api-group-project/`), read 2026-12-22 |
| P22 | Issue types. Cloud `GET /rest/api/3/issuetype` returns, unpaged, the issue types of the projects the user can browse (all of them for a Jira administrator); each has `id`, `name`, `subtask`, `hierarchyLevel`, and `scope` when it belongs to one team-managed project. Data Center `GET /rest/api/2/issuetype` returns all issue types visible to the user; `GET /rest/api/2/issuetype/page` pages them with `query` and `projectIds`. | Cloud v3 OpenAPI `getIssueAllTypes` (reference: `https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-issue-types/`); Data Center 12.0.0 OpenAPI `getIssueAllTypes` (reference: `https://developer.atlassian.com/server/jira/platform/rest/v12000/api-group-issuetype/`), read 2026-12-22 |
| P23 | Priorities. Cloud `GET /rest/api/3/priority/search` returns a paginated list (`maxResults` default 50, `isLast`), optionally limited by `projectId` or `priorityName`; Cloud `GET /rest/api/3/priority` is deprecated. Data Center `GET /rest/api/2/priority` returns all priorities; `GET /rest/api/2/priority/page` pages them with `query`. Each priority has `id` and `name`. | Cloud v3 OpenAPI `searchPriorities` (reference: `https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-issue-priorities/`); Data Center 12.0.0 OpenAPI `getPriorities` (reference: `https://developer.atlassian.com/server/jira/platform/rest/v12000/api-group-priority/`), read 2026-12-22 |
| P24 | Status categories. Cloud `GET /rest/api/3/statuscategory` and Data Center `GET /rest/api/2/statuscategory` list the status categories, each with `id`, `key`, `name`, `colorName`. The Data Center JQL fields reference: every status belongs to one of three categories, To Do, In Progress and Done, which cannot be added or removed; example `statusCategory = "To Do"`. The Cloud JQL fields reference has no status-category entry of its own; it names `statusCategory = Done` (under Resolution) as the way to find resolved work in service team-managed spaces, where the resolution field does not exist. | Cloud v3 OpenAPI `getStatusCategories` (reference: `https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-workflow-status-categories/`); Data Center 12.0.0 OpenAPI `getStatusCategories` (reference: `https://developer.atlassian.com/server/jira/platform/rest/v12000/api-group-statuscategory/`); JQL fields references `https://support.atlassian.com/jira-software-cloud/docs/jql-fields/`, `https://confluence.atlassian.com/jirasoftwareserver/advanced-searching-fields-reference-939938743.html`, read 2026-12-22 |
| P25 | Favourite filters. Cloud `GET /rest/api/3/filter/favourite` returns the user's visible favourite filters (owned by them or shared with them; a favourite that is later made private is not returned). Data Center `GET /rest/api/2/filter/favourite` returns the logged-in user's favourite filters. Each filter has `id`, `name`, `jql`, `viewUrl` (Cloud example `https://your-domain.atlassian.net/issues/?filter=10100`), `searchUrl` and `favourite`. `GET /filter/{id}`: Cloud answers 400 when the filter is not found or the user cannot view it; Data Center documents only 200 and 401. | Cloud v3 OpenAPI `getFavouriteFilters`, `getFilter`, schema `Filter` (reference: `https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-filters/`); Data Center 12.0.0 OpenAPI `getFavouriteFilters`, `getFilter`, schema `FilterBean` (reference: `https://developer.atlassian.com/server/jira/platform/rest/v12000/api-group-filter/`), read 2026-12-22 |
| P26 | Cloud search rejects an unrestricted query: for `GET` and `POST /rest/api/3/search/jql` the `jql` "requires a bounded query. A bounded query is a query with a search restriction"; the unbounded example is `order by key desc`, the bounded one `assignee = currentUser() order by key`; `ORDER BY` takes at most 7 fields; 400 "if the search request is invalid". Data Center `GET /rest/api/2/search` answers 400 "if there is a problem with the JQL query" and documents no bounded-query rule. | Cloud v3 OpenAPI `searchAndReconsileIssuesUsingJql` (reference: `https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-issue-search/`); Data Center 12.0.0 OpenAPI `search_1` (reference: `https://developer.atlassian.com/server/jira/platform/rest/v12000/api-group-search/`), read 2026-12-22 |
| P27 | JQL clauses, as both references document them: `assignee is empty` matches unassigned issues; `watcher = currentUser()` finds issues you are watching; `reporter` accepts `currentUser()` with `=` (example `reporter = currentUser() and assignee != currentUser()`); `resolution = unresolved` finds issues with no resolution; `project = "ABC"` (by key, name or id) with `IN` supported, which the Cloud reference now documents under the name `space`; `type`, alias `issueType` (Data Center) or `workType` (Cloud), example `issueType in (Bug,Improvement)`; `priority = High`; `due`, alias `dueDate`, compares the date only; `updated` takes relative `w`, `d`, `h`, `m` values, "Be sure to use quote-marks" (example `updated < "-2w"`), and its results are "relative to your configured time zone (which is by default the Jira server's time zone)"; `startOfDay()` and `endOfDay("inc")`, where `inc` is `(+/-)nn(y|M|w|d|h|m)` and an omitted unit means days; `filter = 12000` searches a saved filter, and searching by id is "safer … than by filter name". `currentUser()` works only for a logged-in user. | `https://support.atlassian.com/jira-software-cloud/docs/jql-fields/`, `…/jql-functions/`, `…/jql-operators/`; `https://confluence.atlassian.com/jirasoftwareserver/advanced-searching-fields-reference-939938743.html`, `…/advanced-searching-functions-reference-939938746.html`, `…/advanced-searching-operators-reference-939938745.html`, read 2026-12-22 |
| P28 | Rate limiting. Cloud: "When any limit is exceeded, Jira returns an HTTP 429 Too Many Requests response", and apps should respect the `Retry-After` header (example `Retry-After: 1`) and back off. Data Center, when an administrator turns rate limiting on: requests beyond the limit "end in a 429 error message – too many requests", and a `retry-after` header says "how long you need to wait". JiraBar does not decode a 429 or read either header today; Alamofire's validation error is shown. | `https://developer.atlassian.com/cloud/jira/platform/rate-limiting/`; `https://confluence.atlassian.com/adminjiraserver/improving-instance-stability-with-rate-limiting-983794911.html`, read 2026-12-22; `getIssuesByJql` |

## Brief-requested behaviour (owner quality brief, to be built)

These come from the owner's brief, not from the job record. Copy may state them once built.

| ID | Behaviour requested | Brief line |
| --- | --- | --- |
| R1 | A freshness promise: source, maximum age before misleading, and how the UI shows it; source-update time kept distinct from last successful fetch. | "freshness promise", "keep source-update time distinct from last successful fetch" |
| R2 | A full state inventory: preview, unconfigured, empty, loading, fresh, stale, offline with cache, unavailable without cache, auth required. | "state inventory" |
| R3 | Cached content renders first; the surface never blocks on the network. | "Render cached content first, never block on network" |
| R4 | Explicit labels such as "Needs you" and "Last updated"; monospaced digits for counts and times. (The freshness label both surfaces use is "Updated {age}", owner decision 2026-12-22, Shared visual language below.) | "explicit labels", "monospaced digits" |
| R5 | No false "all clear" when state cannot be verified. | "No false 'all clear'" |
| R6 | Keyboard-reachable primary action, no hover-only functions, discoverable Settings, Help and Quit without a Dock icon. | macOS section of the brief |
| R7 | Settings, history and long forms live in separate windows, not in the compact surface. | "settings/history/long forms in separate windows" |
| R8 | Domain (StatusSnapshot, Priority, FreshnessPolicy, Route) and Presentation (Summary, DesignTokens, PreviewFixtures) separated from views; priority, freshness and routing unit-tested. | "Implementation shape" |

## Users

See `.considered/JOBS.md` (`record: hypothesis`, one performer `J1`). No claim about people is made in this file.

## Decision context

> The performer decides which open issue to pick up next, within a glance between tasks,
> using the issues their JQL returns; being wrong costs opening Jira in the browser to decide, or picking the wrong work.

Source: the owner-ranked main job in the handoff (hypothesis, `JOBS.md` J1). The time budget is not measured.

**Current workaround:** the Jira web app, email or Slack notifications, or not checking until asked (hypothesis, `JOBS.md` C1 to C3).
**Observable successful outcome:** the performer picks the next issue from the compact surface without opening the browser to decide (hypothesis, `JOBS.md` J1 `Wrong if:`).

## Voice and boundaries

**Register:** calm, factual, plain English, sentence case; states the next decision ("Sign in to see your issues", "Updated 12 min ago"; revised 2026-12-22 to the shared terms below).
**Never sounds or looks like:** an alarm, a notification centre, a dashboard of badges; a Jira web-app clone inside a popover.
**Anti-references:** loud red badges for routine counts; nested cards with outlines; hover-only controls; a false "You're all caught up" when the last refresh failed; colour-only status.
**Out of scope:** issue editing beyond workflow transitions, comments, creating issues in-app (stays a browser link), multi-account, widgets, Live Activities, history views, a daily report.

## Shared visual language (owner decision, 2026-12-22)

Source: owner, 2026-12-22, `elicited (owner)`, relayed by the coordinator: chosen for `menu-bar-popover` ("Things-style calm") and applied to `settings` (`settings/FRAME.md` OD-V1). It governs restraint on both surfaces; each surface keeps its native macOS controls and layout.

| Rule | Statement |
| --- | --- |
| Calm | Quiet surfaces with one clear anchor per view. Generous whitespace instead of boxes, outlines or nested cards. |
| Section headers | Sentence case: a bold title with an optional faint count. No all caps, no decorative icons. |
| Rows | One line wherever possible. Secondary information in `.secondary`, and only where it adds meaning. |
| Colour | Red only for errors and overdue. |
| Materials | Native controls and system materials only. No custom glass, no opaque custom backgrounds, no Things branding. |

Shared copy terms, one per concept on both surfaces:

| Concept | Term | Not |
| --- | --- | --- |
| When the issues were last fetched | "Updated {age}" (" · updated {age}" after a lead) | "Last updated", "synced" |
| The sync action and its progress | "Refresh", "Refreshing…" | "Update", "Updating…", "Refresh now", "sync" |
| Asking Jira whether the settings work | "Check" ("Check connection", "Checked {time}") | "check" for a refresh or as an instruction to look at something |
| Opening an issue in the browser | "Open in Jira" | "View in Jira" |

R4's "Last updated" is an example of an explicit label; "Updated {age}" is the explicit label both surfaces use. Jira's own `updated` field keeps its owner names ("Updated in the last 7 days", "Recently updated").

## Constraints

| Area | Known constraint | Evidence | Effect on design |
| --- | --- | --- | --- |
| Data | One JQL search per refresh; `maxResults` caps the set; no `updated`, `priority`, `duedate`, or `statusCategory` decoded today; an empty stored query runs "My open issues" (`DefaultQuery.myOpenIssues`, owner decision OD-Q7 in `settings/FRAME.md`), so an empty query is not "not set up". | `JiraClient`, `JiraDtos`, `DefaultsExtensions`, `DefaultQuery` | Any ranking needs added fields in the same search; a capped set makes every count a lower bound. |
| Data | Cloud uses REST v3 `search/jql`, Server REST v2 `search`; transitions always v2. | `JiraEndpoints` | Added fields must exist on both; date fields arrive as strings in both. |
| Platform | macOS 26.0 minimum; accessory app; sandbox with `network.client` only. | `AGENTS.md`, entitlements | Settings, Help, Quit must be reachable from the compact surface; no server entitlement. |
| Platform | `AppDelegate` is the coordinator for the status item, timer and refresh. | `AGENTS.md` | The redesign keeps a coordinator object; views stay passive. |
| Performance | Refresh is a single request; transitions come via `expand`, not per-issue calls. | commit `ff6c4bb` | No per-issue requests may be added to ranking. |
| Brand | Template Jira mark in the menu bar; system appearance elsewhere. | `AppDelegate` | Status item stays monochrome template; any state variant is a symbol or shape, not colour. |
| Compliance or accessibility | Secrets in Keychain only; VoiceOver labels exist on rows, symbols and preference controls. | `AGENTS.md`, commit `df2eb62` | Cache files never hold credentials; every new element carries a label. |
| Delivery | Closure-based Alamofire; no new Defaults keys without need; keep existing key names. | `AGENTS.md` | Spec adds the minimum new keys and names them; networking stays callback-based. |

## Assumptions

| ID | Assumption | Why it is safe to proceed | Impact if wrong | Validation path |
| --- | --- | --- | --- | --- |
| A1 | The query the performer chooses mostly returns issues assigned to them: the default ("My open issues") does, and the settings filters can also show unassigned issues or anyone's (`settings` OD-Q2). | Every row still shows its assignee (or "Unassigned"), so a wrong assumption misranks a row but never hides whose issue it is. | A "Needs you" signal on someone else's issue would mislead. Since the owner decision of 2026-12-22, `menu-bar-popover` checks the assignee itself (P18, P19), so this assumption now affects only which issues are listed, not what "Needs you" counts. | Desk: read the stored `jql` on the owner's machine (`JOBS.md` RQ2). |
| A2 | `duedate`, `priority`, `updated` and `status.statusCategory` are present on both Cloud and Server search responses when requested in `fields`. | They are standard Jira system fields in v2 and v3. | Ranking signals would be missing on one instance type. | Desk: one fixture capture per instance type in the prototype phase. |

## Blocking facts

None.
