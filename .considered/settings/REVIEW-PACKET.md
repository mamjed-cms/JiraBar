# Considered review packet v1

Prepared by the build context on 2026-12-22 for revision 7 of the `settings` specification and frozen. It contains evidence, not a defense of the design. Every snapshot below is copied byte for byte from the workspace file named in its heading as of this date, with that file's SHA-256 at freeze time; the reviewer does not need those files, and must not request the builder's reasoning. A later revision of the artifact re-freezes this packet; it is never edited in place.

## Reviewer instructions

Review the artifact adversarially: find reasons it fails. Judge the artifact and evidence, not presumed intent. Do not request the builder's reasoning. Run the pass order and gate in the considered skill's `references/critique.md`, routing to `references/accessibility.md`, `references/states.md`, `references/actions.md`, `references/forms.md`, `references/ia.md` and `references/hierarchy.md` only as findings require. Run every pass on the whole artifact; do not limit the review to what changed in revision 7. Fill the steelman section below. Name what works so later fixes do not regress it.

This is a follow-up review of revision 7, by a reviewer who has not reviewed this surface before. Earlier reviews exist in the workspace: of revision 5 (`.considered/settings/REVIEW.r1.json`) and of revision 6 (`.considered/settings/REVIEW.r2.json`, and `.considered/settings/REVIEW.json`, now marked stale). None is part of this packet: do not open them or use their findings, and write a new `REVIEW.json` in place of the stale one rather than editing it. Reviews of the sibling surface `menu-bar-popover` are not part of this packet either: do not open them, and do not open that surface's files beyond the excerpts below (they are being revised in parallel; the excerpts are its committed version). The artifact's §12 is a change record that names the earlier reviews' finding ids; it is not evidence that any change works, and the gate must not credit a fix because §12 lists it. §12 also lists cross-surface notes that propose changes to the issue window; they are proposals, not facts of the frozen issue-window excerpts. No finding quota applies to this pass: report every finding the evidence supports, and invent none to reach a count.

The job record is `record: hypothesis`: run `JOB-12`. Every product behaviour the artifact states must trace to the Product context snapshot (including the Jira API and JQL facts P21 to P27 and the rate-limiting fact P28), to an owner decision in the Frame snapshot (`OD-Q1` to `OD-Q14`, `OD-S1`, `OD-V1` and the declined live count), to the shared visual language in the Product context snapshot, to a frozen `menu-bar-popover` owner decision (`OD1` to `OD12`), or to the frozen `menu-bar-popover` design excerpts below, never to the job trace. Owner decisions are constraints of the brief, not claims to verify; if the evidence shows that one harms the surface, say so in a finding that names the decision, and the owner decides. `OD-Q14` (closing Settings refreshes a deliberately saved site without a check, with the leak fixed at its source) and `OD-V1` (the shared visual language and copy terms) are such constraints. Labelled assumptions (`A#`) are design inputs, not facts; check that copy never states one as a product fact. The macOS platform facts the artifact relies on are listed in its §10 and in the evidence table below; check them against developer.apple.com if a finding depends on them. The delivery is a specification with no render: mark visual, responsive, contrast and render accessibility gates `blocked`, never `pass`, and say so in `limitations`. Sample values in the artifact are illustrative.

## Review identity

**Surface id:** `settings`
**Review pass:** follow-up (revision 7), fresh reviewer
**Fresh context:** to be set by the reviewer (`true` only if the reviewer has not seen the build conversation)
**Review scope:** `specification-only`
**Artifact under review:** `.considered/settings/DESIGN.md` (the whole file: §1 contract fields, §2 layout with §2.2 the window's zones and grouping, §2.3 the builder, §2.4 lists, §2.5 paste, Edit in Jira and Advanced, §2.6 storage, drafts, closing, the connection gate and the save check, §2.7 the shared visual language and terms, §3 state matrices with the §3.1 precedence, §4 copy, §5 keyboard and VoiceOver, §6 architecture with the reader and the test matrices, §7 build placement, §8 supersession ledger, §9 outcomes, §10 limitations, §11 open questions, §12 change record), SHA-256 `df8e2d8273d128bb2c58430bc7efacbb993e3cac268a0760decfaf94fe19ab92` at freeze
**Preview or screenshot evidence:** unavailable: specification only; no settings source has been built from this artifact
**Contract placement:** sidecar (`.considered/settings/CONTRACT.md`); when built, the same block goes in a `/* */` comment at the top of the settings view file

## Frozen inputs

### Product context (snapshot of `.considered/PRODUCT.md`, SHA-256 `22135450fa57d2093e585e92e2398a492eeeb45688e82a807efee488f89aa090`)

````text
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
````

### Frame (snapshot of `.considered/settings/FRAME.md`, SHA-256 `b865b6cdf28c787bb0f6e8673a4fd2a7fa13ddfc7544b0928e3ad6f102bf34ea`)

````text
# Frame

**Surface id:** `settings`
**Route:** `frame x operate x flow`
**Delivery:** specification
**Target:** `JiraBar/Views/PreferencesView.swift`, `AppDelegate.openPreferencesWindow`; specification-only, no source change
**Status:** ready
**Revision:** 7, 2026-12-22: the review of revision 6 (`REVIEW.r2.json`, stale; REVISE 94/140; F1 to F17) applied, F3 in the form the owner decided (OD-Q14); owner decisions OD-Q13, OD-Q14 and the shared visual language OD-V1 recorded below; the flow's Exit, Risk and Draft behavior revised; A14 and A38 revised. Changes are listed in `DESIGN.md` §12. Revision 6, 2026-12-22: the review of revision 5 (`REVIEW.r1.json`, stale; REVISE 101/140; F1 to F18) applied except F14, which the owner declined (OD-Q9); owner decisions OD-Q9 to OD-Q12 recorded below; A28, A32 and A37 resolved by them; A39 to A41 added. Changes are listed in `DESIGN.md` §12. Revision 5, 2026-12-22: choosing issues is always visual (owner decisions OD-Q1 to OD-Q8 and OD-S1 below, which replace revision 4's rows of the same ids). The Filters | JQL switch, the fixed "Assigned to: You" row and the Sort by filter are gone; facets, presets, saved filters and paste fill a builder, and raw JQL lives only under a collapsed "Advanced" disclosure.

## Job trace

**Record:** `hypothesis`
**Performer:** `J1`
**Job stage:** hire moment (setup), and Confirm when a sync problem sends the performer here
**Outcomes served:** `O3` (a connection that keeps data current, with its state visible); the rest is `not job-driven` (required to connect, `JOBS.md` scope ledger)
**jobs-score:** `6/12`
**Inherited assumptions:** `A1`, `A2` (`PRODUCT.md`), `A3` (`JOBS.md`)
**Anti-needs:** `X3` (credentials outside Keychain and the configured host), `X1` (noise)
**Arrival state (hypothesis):** At first launch, after the compact window says the token or query was rejected, or when the list shows the wrong issues, the developer opens Settings with their Jira site address and a token from their Atlassian or Jira profile at hand, and sometimes a Jira search they already use.
**Exit state:** so I can close Settings knowing JiraBar is syncing the right issues.
**Mode from job record:** hire (setup) would suggest `persuade`; overridden to `operate` because the performer already chose the client (`E6`) and the finish is a completed configuration, not a commitment.
**Break-stage P0 question:** the main job's break stage (Locate) is not on this surface. Its Confirm break (`E5`, trusting the data) is: Q1 asks whether JiraBar is syncing.

## Brief score

| # | Dimension | 0 | 1 | 2 | Score | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| PS1 | Human named | "users" | a role | a role with expertise level and context of use | 1 | J1 (hypothesis cap) |
| PS2 | Decision named | none | implied | explicit decision with a time budget | 2 | decision below; minutes at setup |
| PS3 | Consequence named | none | vague | specific cost of being wrong | 2 | empty or wrong list; a query the person had to write; X3 |
| PS4 | Frequency named | none | approximate | specific cadence and trigger | 1 | first launch, token rejection, wrong list (hypothesis cap) |
| PS5 | Success measurable | none | subjective | observable behavior change or metric | 1 | O3 measure (hypothesis cap) |
| PS6 | Scope bounded | open ended | loosely bounded | explicit in and out of scope | 2 | the P10 settings; the owner's facet, preset, saved-filter and paste list (OD-Q2 to OD-Q5); a live match count declined |
| PS7 | Constraints known | none | some | data, platform, performance, compliance, brand | 2 | Keychain only, Defaults keys fixed (OD-S1), Jira API facts P21 to P27, HIG settings window rules |
| PS8 | Current state known | none | anecdotal | existing behavior, workaround, or prior art documented | 2 | `PRODUCT.md` P10, P11, P13, P14 from source; `DefaultQuery` |

**Total:** 13 / 16
**Gate:** proceed

## Decision

> The developer decides whether JiraBar is connected to the right Jira site, with a credential Jira accepts, and shows the issues they mean, chosen by picking rather than writing a query, within a few minutes at setup or when a sync problem sends them here; being wrong costs an empty or wrong list, or a token pasted where it should not go.

**Human goal:** complete
**Observable finish:** the status block at the top reads connected, with a recent update time (and the issue count once a sync has run the stored query); the Issues section names what it shows ("My open issues", a saved filter, or the picked filters) and Jira accepted it; the window closes.
**Current workaround or alternative artifact considered:** the current Preferences window (P10): Cloud or Server picker, fields, a free-text "JQL Query:" field with the hint "Use advanced search in Jira to create a JQL query and then paste it here.", and a Test button whose result is an icon.

## Mode and surface choice

**Mode:** operate
**Mode evidence:** a settings task with a completed configuration as the finish (`forms.md`).
**Surface route:** flow
**Why this is one surface:** every field feeds one result, a working sync of the intended issues; the status block judges that result.
**Mode collision rejected or split:** About stays a separate window (deferred, unchanged). No account switching. Jira's own search stays in Jira ("Edit in Jira"); JiraBar does not embed a query editor beyond the Advanced field.
**Dashboard type:** not a dashboard

## Flow facts

| Need | Capture |
| --- | --- |
| Entry | First launch (the compact window's unconfigured state offers "Open Settings"); a sync problem line with an "Open Settings" button that opens Settings with the failing field focused; ⌘, or the gear in the compact window; the status item's secondary-click menu. Resumes with every saved value. |
| Primary job | a connection Jira accepts, returning the intended issues |
| Steps | one pane, four sections in dependency order: Jira site → Sign-in → Issues (the builder, then the ways in from Jira, then the limit) → Refresh. Each section validates its own fields; the status block judges the whole. |
| Exit | close the window (⌘W or the close button; Esc never closes it, OD-Q14). Closing discards any site, Jira URL or Advanced edit not saved with Return, then reschedules the refresh timer and refreshes (P2) with the saved values, including a saved site no check has succeeded with (OD-Q14). Every other value was saved as it changed. |
| Risk | privacy: the token, a pasted link to another site (nothing is sent to it, P14), and a site address committed half-typed. A half-typed address is never saved: the site fields save on Return (or "Check connection") only, closing discards an unsaved edit, and every refresh reads saved values only. While Settings is open, no automatic request goes to a changed site or credential until "Check connection" or a sync has succeeded with it; closing Settings refreshes the saved site, by owner decision (OD-Q14). Replacing a query removes conditions; it applies with a receipt that names what it replaced, and "Put back query" stays until the window closes. No other destructive action exists. |
| Draft behavior | the site and Jira URL fields, and the Advanced JQL field, edit a draft that saves when Return is pressed (the site fields also when "Check connection" is pressed) and is discarded when the window closes; leaving the field does not save it and shows "Not saved. Press Return to save it."; the other text fields autosave as typed (existing `DebounceTextField`); secrets written to the Keychain on change (existing `@FromKeychain`); every facet, preset, saved-filter or paste change writes the existing `jql` key at once, `""` for the default (OD-S1). No Save button, matching macOS settings windows. |

## Question inventory

| ID | Tier | Question | Decision it drives | Frequency | Default or disclosed | Outcome |
| --- | --- | --- | --- | --- | --- | --- |
| Q1 | P0 | Is JiraBar connected and syncing my issues? | close Settings, or fix something | every open | default | O3 |
| Q2 | P1 | Which Jira site am I connecting to? | enter or correct the site | setup | default | not job-driven: required to connect |
| Q3 | P1 | Does Jira accept my sign-in, and where is it kept? | paste a new token, or trust the stored one | setup, token expiry | default | constraint (security) |
| Q4 | P1 | Which issues will it show? | pick a starting point, then adjust the filters | setup, occasional | default | O3 |
| Q5 | P2 | What do I fix when it isn't working? | go to the failing field | on failure | default when failing | O3 |
| Q6 | P2 | How often does it check Jira? | change the interval | rare | default | O5 |
| Q7 | P2 | How many issues does it show? | change the limit | rare | default | O3 |
| Q8 | P3 | Where do I get a token? | open the token page | first setup | default footnote | not job-driven: setup help |
| Q9 | P2 | Does Jira accept the issues I picked? | keep the choice, or change the condition Jira names | after each change | default, after a change | O3 |
| Q10 | P3 | Can I use a search I already have in Jira? | pick a saved filter, or paste its link | setup, occasional | saved filters in the starting-point menu; paste in the Issues section, after the filters | not job-driven: owner decision (OD-Q4, OD-Q5) |
| Q11 | P3 | What exactly does JiraBar ask Jira for? | read or edit the query by hand | rare | disclosed (collapsed "Advanced") | not job-driven: owner decision (OD-Q6) |

## Object model

| Object | Identity | Ranked attributes | States | Relationships | Actions |
| --- | --- | --- | --- | --- | --- |
| Connection | the site (`<org>.atlassian.net` or the Server URL) | instance type; credential state; last successful sync; issue count | not set up, not checked yet, checking, connected, sign-in rejected, site unreachable, site invalid, query rejected, rate limited, stale | uses one credential and one query | check connection |
| Credential | the account (email or username) | auth type (Cloud token, Server PAT, Server password); stored in Keychain | empty, saved, rejected | belongs to a connection | replace (paste), get a token (Cloud) |
| Query | the stored `jql` text; empty means "My open issues" (OD-Q7) | how it reads as filters; the starting point it matches; whether Jira accepted it | default; a preset; a saved filter; filters; partly filters (conditions the filters cannot show are kept and listed); Advanced only (cannot be shown as filters); needs a filter (nothing restricts it); checking; accepted; rejected by Jira (with Jira's message) | runs on the connection; read and written by pure `Core/` logic (OD-S1) | start from a preset or saved filter, change a facet, paste a link or query, put back the query from before a replacement, edit in Jira, edit by hand under Advanced |
| Facet catalogue | the site | projects, issue types, priorities, starred filters, each loaded from Jira | not available yet (no site or sign-in), waiting for a check (site or sign-in changed), loading, loaded, failed, can't reach the site, rate limited, offline, needs sign-in, empty, long (searchable) | belongs to the connection; lives for the window's lifetime only (P12) | search, retry |
| Search link | the pasted text | host; `jql` or `filter` parameter; raw JQL | fills the filters, fills them partly, used as written, another site's link, not a Jira link or query | targets the query; never fetched | paste, use its query (another site's `jql` link only) |
| Schedule | refresh interval | minutes | one of 1, 5, 10, 15, 30 | drives the timer | change |

## Where the evidence disagrees

`JOBS.md` names no split that touches this surface.

## Candidate elements and deletions

| Element | Answers question | Keep, disclose, or delete | Reason |
| --- | --- | --- | --- |
| Status block (connection judgment, last update, fix links) | Q1, Q5 | keep | the flow's P0; replaces the icon-only Test result |
| Site fields (Cloud/Server picker; org or URL) | Q2 | keep | existing fields and labels |
| Sign-in fields and "Check connection" | Q3 | keep | existing fields; Test renamed to its outcome |
| Keychain note | Q3 | keep | answers F4 with a source fact (P14) |
| "Start from" menu: the four presets and the starred saved filters | Q4, Q10 | keep (new) | OD-Q3, OD-Q4: one choice fills the builder |
| Assigned to and Status | Q4 | keep (new) | OD-Q2; the two facets every preset sets |
| Projects, Issue types, Priority (multi-select, loaded from Jira) | Q4 | keep (new) | OD-Q2; projects searchable for long lists |
| Due, Watching, Reported by me, Updated in the last 7 days | Q4 | keep (new) | OD-Q2, OD-Q8; visible by default (OD-Q9) |
| "More filters" disclosure over Issue types, Priority, Due and the three switches | Q4 | delete (declined) | owner declined it (OD-Q9); density is handled by grouping and spacing |
| Query receipt: Jira's check, the saved-filter row, conditions the filters cannot show, the needs-a-filter notice | Q9, Q4 | keep (new) | OD-Q6 (never dropped silently); Jira's validation error on save (owner) |
| Paste a Jira link or query | Q10 | keep (new) | OD-Q5 |
| Edit in Jira | Q10 | keep (new, replaces "Preview in Jira") | OD-Q5 |
| Advanced (editable JQL), collapsed | Q11 | disclose | OD-Q6: never a peer mode, never the default path |
| Issue limit | Q7 | keep | existing `maxResults`, validated |
| Refresh interval | Q6 | keep | existing values |
| Token help link | Q8 | keep | existing footnote link (Cloud) |
| Centered form with spacers | layout | replace | grouped form, the system settings layout |
| Icon-only Test result | Q3 | replace | text result with time |
| Window title "Preferences" | chrome | replace | "JiraBar Settings" (macOS naming) |
| "Query missing" as a setup problem | Q1, Q5 | delete | an empty query runs "My open issues" (OD-Q7) |
| "Find issues with: Filters / JQL" switch | Q4 | delete | OD-Q6: raw JQL is never a peer mode |
| Fixed "Assigned to: You" row | Q4 | delete | OD-Q2: Assigned to is a facet (Me, Unassigned, Anyone) |
| Sort by filter | Q4 | delete | not among the owner's facets; the builder sorts newest updated first (OD-Q11) |
| Live "N issues match" count, and the match count in the check result | Q4 | delete | owner declined a live count |
| "Replace your JQL query?" alert | Q4 | delete | replacements apply with a receipt that names what it replaced, and "Put back query" |

## Owner decisions, 2026-12-22

Source: owner decision interview, 2026-12-22, `elicited (owner)`, relayed by the coordinator. These are product decisions, recorded as constraints for this surface. They replace the rows with the same ids in revision 4 (an earlier interview the same day): that revision's OD-Q1 ("Unresolved" default) now sits in OD-Q2, its OD-Q2 (the Updated switch and the "Recently updated" preset) in OD-Q2 and OD-Q3, and its OD-Q3 ("Next 7 days" includes overdue) in OD-Q8. OD-Q7 was decided earlier the same day and is already built (`DefaultQuery`, commits `48bdedf` and `4ffc5be`).

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q1 | Asking users to write a query string is a failure. Choosing which issues JiraBar shows must always be visual, and typing JQL is never required. | `DESIGN.md` §2.3 to §2.5: every query is reachable through presets, saved filters, facets or paste; Advanced is optional |
| OD-Q2 | Visual builder facets: Assigned to (Me, Unassigned, Anyone); Status (Unresolved, the default, To do, In progress, Done: Jira status categories); Projects (multi-select, loaded from Jira, searchable for long lists); Issue types (multi-select, loaded); Priority (multi-select, loaded); Due (Overdue, Next 7 days, Any); Watching; Reported by me; Updated in the last 7 days (a switch). JiraBar generates the JQL behind the scenes. | `DESIGN.md` §2.3 facet table, §2.4 lists; "Any status" added because OD-Q3 needs it |
| OD-Q3 | Presets are pre-filled builder states: My open issues (the default; generates exactly `DefaultQuery.myOpenIssues` = `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC`), Reported by me, Watching, Recently updated (assigned to me, any status, updated in the last 7 days, newest first). Any status therefore needs representing. | `DESIGN.md` §2.3 presets; A32 for the two presets whose status and assignee the decision does not state |
| OD-Q4 | A saved-filter picker lists the user's favourite Jira filters (`/filter/favourite`, P25) and uses `filter = <id>`. | `DESIGN.md` §2.3 "Start from", §2.4 saved-filter row |
| OD-Q5 | Pasting a Jira search or filter URL, or raw JQL, fills the builder where it maps. "Edit in Jira" opens the current query in Jira's own search. | `DESIGN.md` §2.5; A33 |
| OD-Q6 | Editable raw JQL exists only under a collapsed "Advanced" disclosure, never as a peer mode and never as the default path. A query that can't be shown as facets is stated plainly and opened in Advanced. Conditions are never dropped silently. | `DESIGN.md` §2.5 Advanced, §3 query readings, §6 round trip |
| OD-Q7 | An empty stored query = My open issues, and is not "not set up". | `DESIGN.md` §2.3, §3 ("Not set up" names only the site and the sign-in). Supersedes the `PRODUCT.md` Data constraint "JQL default is empty (unconfigured)", now corrected there. |
| OD-Q8 | "Next 7 days" includes overdue (`duedate <= endOfDay("+7d")`). Overdue is also its own choice. | `DESIGN.md` §2.3 Due, with the footnote "Includes overdue issues."; A25, A29 |
| OD-S1 | No new Defaults key and nothing encoded in `jql`. The builder state is derived from the stored `jql` by pure `Core/` parse and generate logic. The default builder state writes `""`. | `DESIGN.md` §2.6 storage rules, §6; `AGENTS.md` storage rules unchanged |
| (owner) | A live "N issues match" count is declined. Jira's validation error is still shown when saving. | `DESIGN.md` §2.6 save check, §3; A13 (revised), A36 |

OD-Q9 to OD-Q12: owner decisions, 2026-12-22, `elicited (owner)`, relayed by the coordinator after the review of revision 5 (`REVIEW.r1.json`). OD-Q9 answers that review's F14; OD-Q10 to OD-Q12 settle the open questions A32, A37 and A28 (revision 5 `DESIGN.md` §11).

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q9 | All nine facets stay visible in the default view (OD-Q2). Review F14 (keep Start from, Assigned to, Status and Projects visible; put Issue types, Priority, Due and the three switches under a "More filters" disclosure with an active count) is declined. The density concern is handled by grouping and spacing only. | `DESIGN.md` §2.2: the facets sit in three system section groups of 3, 3 and 4 rows; ledger T-11 records the declined alternative |
| OD-Q10 | The "Reported by me" and "Watching" presets show unresolved issues assigned to anyone. | `DESIGN.md` §2.3 presets (unchanged values); A32 resolved |
| OD-Q11 | No sort control. The builder always sorts by `updated DESC`, and any other `ORDER BY` found in a pasted or stored query is kept as written. | `DESIGN.md` §2.3 Sort row, §6.1 reader; A37 resolved |
| OD-Q12 | A query with no restriction is refused on Data Center and Server too, the same as Cloud. The builder asks for at least one filter. | `DESIGN.md` §2.3, §2.5 Advanced, §2.6, §3.2 "Needs a filter"; A28 resolved |

OD-Q13, OD-Q14 and OD-V1: owner decisions, 2026-12-22, `elicited (owner)`, relayed by the coordinator after the review of revision 6 (`REVIEW.r2.json`). OD-Q13 and OD-Q14 settle revision 6's two open questions (`DESIGN.md` §11); OD-Q14 decides how that review's F3 is applied. OD-V1 is the visual language the owner chose for `menu-bar-popover` the same day; Settings must match it while staying a native settings window.

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q13 | After a query change there is no immediate refresh. The change applies at the next scheduled refresh, as specified. | `DESIGN.md` §2.6 "A sync finishes", §3.1 E2 lead (b) "Your changes apply at the next refresh"; SS-01 |
| OD-Q14 | Closing Settings still refreshes a deliberately saved site when it changed, even without "Check connection". The close refresh is not gated on a checked connection; the half-typed-host leak (review F3) is fixed at its source instead: no Esc-to-close (Settings closes with ⌘W or the close button, as standard); an edit not committed with Return is discarded on close, not saved; a refresh only ever uses committed values. | `DESIGN.md` §2.1, §2.2 E4, E10.3, §2.5, §2.6 "Settings closes", §5, §6 `SettingsDraft`, AT-04, AT-05; flow facts Exit, Risk, Draft behavior above |
| OD-V1 | Shared visual language, "Things-style calm" (owner-chosen for the issue window): calm and quiet, one clear anchor per view, generous whitespace instead of boxes, outlines or nested cards; section headers in sentence case, a bold title with an optional faint count, no all caps and no decorative icons; one-line rows wherever possible, secondary information in `.secondary` and only where it adds meaning; red only for errors and overdue; native controls and system materials only, no custom glass, no opaque custom backgrounds, no Things branding; shared copy terms with the issue window ("Updated {age}" for freshness, "Refresh" for the sync action, "Open in Jira"), one term each for refresh, check and update on both surfaces. The nine visible facets (OD-Q9) and the Advanced-only JQL (OD-Q6) stay. | `DESIGN.md` §2.7 (rules and terms), §2.2, §3, §4; `PRODUCT.md` Shared visual language; cross-surface notes in `DESIGN.md` §12 |

## Assumptions

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A1 | Inherited from `PRODUCT.md`. | — | RQ2 |
| A13 | (revised, revision 5) "Check connection" runs the existing credential probe (P11) and then one search with the current query and `maxResults=1`. It reports whether the site, the sign-in and the query work, never how many issues match (owner declined a count). The issue count in the status block is the last sync's (P3). | — | Fixture capture, phase 1 |
| A14 | (revised, revision 7) The issue limit accepts whole numbers of 1 or more; no upper bound is enforced or stated. Jira may return fewer issues than the limit asks for (Cloud `search/jql`: fewer per page when many fields are requested, at most 5000), so the capped notice tells the two causes apart: "Raise the limit to see more." only when the number returned equals the limit, otherwise "Jira sent only {n}. Narrow the filters to see the rest." | A person who sets a very high limit is told that Jira, not the limit, stopped the list. | Desk: Jira docs per instance type; SS-11 |
| A15 | Opening Settings from a sync problem focuses the failing field (token, site, or the Issues section). | — | Slice check |
| A16 | The window stays AppKit-hosted (`NSWindow` + `NSHostingController`) instead of a SwiftUI `Settings` scene, so the existing reuse logic and the AppKit secondary-click menu keep working without moving to a SwiftUI `App` lifecycle. | A later lifecycle move can swap in `Settings`/`SettingsLink` without changing the view. | Decision record in `DESIGN.md` |
| A24 | Retired in revision 5: the fixed "Assigned to: You" row is replaced by the Assigned to facet (OD-Q2). | — | — |
| A25 | Jira evaluates `startOfDay()`, `endOfDay("+7d")` and relative dates on its side, in the time zone of the Jira profile or server (P27 names "your configured time zone (which is by default the Jira server's time zone)" for `updated`). The issue window labels due dates by the Mac's local day. Near midnight, "Overdue" and "Next 7 days" can include or miss an issue by one day compared with the issue window's labels. | Copy never promises a local-day boundary for the filters. | Fixture capture with the Mac and the Jira profile in different time zones |
| A26 | "Unresolved" (`resolution = Unresolved`) relies on the workflow setting a resolution when work is done. An issue moved to a done status without a resolution still matches "Unresolved"; in a service team-managed space, which has no resolution field (P24), "Unresolved" cannot work and Jira's check names the problem. | Such issues stay listed until the workflow sets a resolution. | Desk: run both queries on the owner's site and compare counts |
| A27 | Retired in revision 5: there is no Filters or JQL side to derive (OD-Q6). | — | — |
| A28 | (owner-confirmed, OD-Q12) The builder never writes a query with no restriction, and a query typed under Advanced with no condition is not saved, on Cloud and on Server/Data Center alike. Cloud rejects one (P26); on Server it would list the first issues of every project the account can see. | A person who wants a wide list adds any one filter (one project, for example). | Confirmed by the owner, 2026-12-22 |
| A29 | JQL field names, keywords and function names are case-insensitive, so `duedate` (as OD-Q8 writes it) is accepted although the references name the field `due` with the alias `dueDate` (P27). The reader compares them case-insensitively. | If wrong, Jira's check rejects the Due facet's clause at once and names it. | The save check on a Cloud and a Server fixture, phase 1 |
| A30 | Cloud still accepts `project` in JQL, though its reference now documents the field as `space` (P27). The builder writes `project`; the reader accepts both. Copy says "Projects", the owner's word (OD-Q2). | If wrong, Jira's check rejects the Projects clause on Cloud and names it. | Save check on a Cloud fixture, phase 1 |
| A31 | Inside a double-quoted JQL value, a backslash escapes `"` and `\`. The builder quotes every list value. | A project, type or priority name with a quote mark could be rejected; Jira's check names it. | Unit test plus a fixture with a quoted name |
| A32 | (owner-confirmed, OD-Q10) The "Reported by me" and "Watching" presets set Assigned to: Anyone, keep Status at its default (Unresolved), and turn on their own switch. | A person who expects done issues in those lists switches Status to "Any status". | Confirmed by the owner, 2026-12-22 |
| A33 | Jira search links carry their query in a `jql` parameter (or `jqlQuery` on older Server navigator links) and a saved filter in a `filter` parameter with a positive whole-number id. `/issues/?filter=<id>` is documented (P25 `viewUrl`) and `/issues?jql=` is the route JiraBar already opens (P8); board, browse and older navigator paths are assumed to use the same parameters. JiraBar reads a pasted link locally and never fetches it. | A link form with neither parameter reads as "not a Jira link or query", and nothing changes. | Fixture links from the owner's site, phase 1 |
| A34 | Issue types and priorities are listed once per name (Cloud lists a team-managed project's own types separately, P22) and written to JQL by name, so one name matches that type in every project. | Two different types sharing a name cannot be told apart; both match. | Fixture capture on a Cloud site with team-managed projects |
| A35 | Cloud project lists load the first 100 projects by name (`orderBy=name`) and search the rest with `query` as the person types (P21); Server loads the whole list from `/rest/api/2/project` once and filters it locally. | A Server with thousands of projects returns one large response; the list still filters locally. | Fixture capture on a large site |
| A36 | The save check is one search with the saved query and `maxResults=1`, one second after the last change. It reports only that Jira accepted the query, or Jira's own messages; it never shows a count. | One extra request per settled change while Settings is open. | Fixture capture, phase 1 |
| A37 | (owner-confirmed, OD-Q11) The builder always sorts newest updated first (`ORDER BY updated DESC`) and offers no sort control. A stored or pasted query with another sort keeps that sort as written and lists it with the conditions the filters cannot show; a query with no `ORDER BY` reads as the builder's sort and gains `ORDER BY updated DESC` at its next change. | A person who wants a due-date sort types it under Advanced; it is then kept. | Confirmed by the owner, 2026-12-22 |
| A38 | (revised, revision 7) Jira's validation messages are shown as Jira words them, every one, one per line (above five, "and {n} more" expands the rest in place; none is hover-only). They may use Jira's vocabulary ("work item", "space") instead of JiraBar's. | Two vocabularies in one window. | Fixture capture of a rejected query on Cloud and Server |
| A39 | Cloud accepts the Data Center status category names in JQL: `statusCategory = "To Do"` and `statusCategory = "In Progress"` (P24 documents them for Data Center only). The Cloud JQL fields reference has no status-category entry and names only `statusCategory = Done`; Cloud's `GET /rest/api/3/statuscategory` example lists a category named "In Progress", which supports the spelling but does not document it for JQL. | If wrong, Jira's check rejects the "To do" or "In progress" clause on Cloud at once and names it; the fix is to write the names `/statuscategory` returns (P24) instead of fixed strings. | Save check on a Cloud fixture for each Status choice, phase 1 |
| A40 | On macOS the system Paste button calls its handler only when the clipboard holds at least one string (Apple: the handler is called "with at least one item of the specified `Transferable` type"), so a click with no text on the clipboard reaches JiraBar as nothing. A handler call whose strings are all empty or white space does reach it. | A click with no text shows no receipt; the row's footnote, always visible, says what to copy. | Fixture check in phase 1: click Paste with an empty clipboard, an image on the clipboard, and white space only |
| A41 | `Retry-After` (P28) is read as whole seconds. When a 429 carries no usable value, JiraBar waits 60 seconds. | A different unit would retry too early or too late; the copy shows the computed time, so the person sees when. | Fixture capture of a 429 on Cloud; Data Center with rate limiting on, phase 6 |
| A42 | Closing an `NSWindow` ends editing in its text fields, and SwiftUI reports that as focus leaving the field, so a field that saved on focus loss would save on close. The site, Jira URL and Advanced fields therefore save from a draft on `.onSubmit` (Return) or "Check connection" only, which does not depend on how closing ends editing. | None for the design: if closing does not end editing, the draft is dropped all the same. | Fixture check in phase 1: type into the Jira URL, press ⌘W, reopen, and confirm the saved value and that no request reached the typed host (AT-04) |

## Blocking facts

None. The owner decided the facets, presets, saved filters, paste, Advanced, the default and storage (OD-Q1 to OD-Q8, OD-S1) on 2026-12-22, and the facet visibility, preset scope, sort and the unrestricted-query rule (OD-Q9 to OD-Q12) the same day, and the refresh after a query change, the close refresh and the shared visual language (OD-Q13, OD-Q14, OD-V1) after the review of revision 6; A28, A32 and A37 are now owner-confirmed. The nonblocking gaps A39 to A42 are carried as assumptions with fixture checks. Two nonblocking questions remain for the owner (`DESIGN.md` §11), each with a recommended answer the specification already follows.

## Frame exit

- [x] The brief is scored, and the total is 8 or above or the acceptance is recorded.
- [x] One decision and one mode are declared.
- [x] Dashboard type is declared, or the surface is not a dashboard.
- [x] Q1 has a decision and a P0 candidate.
- [x] Every kept element has a question tag.
- [x] Mode collision is split or rejected.
- [x] All nonblocking gaps are labeled assumptions.
- [x] No unresolved blocking fact affects the next command.
````

### Job trace (verbatim from `FRAME.md`)

````text
## Job trace

**Record:** `hypothesis`
**Performer:** `J1`
**Job stage:** hire moment (setup), and Confirm when a sync problem sends the performer here
**Outcomes served:** `O3` (a connection that keeps data current, with its state visible); the rest is `not job-driven` (required to connect, `JOBS.md` scope ledger)
**jobs-score:** `6/12`
**Inherited assumptions:** `A1`, `A2` (`PRODUCT.md`), `A3` (`JOBS.md`)
**Anti-needs:** `X3` (credentials outside Keychain and the configured host), `X1` (noise)
**Arrival state (hypothesis):** At first launch, after the compact window says the token or query was rejected, or when the list shows the wrong issues, the developer opens Settings with their Jira site address and a token from their Atlassian or Jira profile at hand, and sometimes a Jira search they already use.
**Exit state:** so I can close Settings knowing JiraBar is syncing the right issues.
**Mode from job record:** hire (setup) would suggest `persuade`; overridden to `operate` because the performer already chose the client (`E6`) and the finish is a completed configuration, not a commitment.
**Break-stage P0 question:** the main job's break stage (Locate) is not on this surface. Its Confirm break (`E5`, trusting the data) is: Q1 asks whether JiraBar is syncing.

````

### Structure (snapshot of `.considered/settings/STRUCTURE.md`, SHA-256 `afdbadc8194e22d841a4cac6fe336ded8823c32da8d8eb65fa3dae6d15a69b7d`)

````text
# Structure

**Surface id:** `settings`
**Route:** `structure x operate x flow`
**Frame:** `.considered/settings/FRAME.md`
**Target:** specification-only (`.considered/settings/DESIGN.md`)
**Status:** ready
**Revision:** 7, 2026-12-22: the review of revision 6 applied (F1 to F17; F3 as the owner decided, OD-Q14): the site and Advanced fields save on Return only and closing discards an unsaved edit; Esc no longer closes the window; the check line shows only its time; "Start over" becomes "Use My open issues"; saved-filter load states leave the "Start from" menu; E7.5 and E7.6 lead lines move to `.callout`; the shared visual language (OD-V1) applied as principles below; actions A1, A2, A7, A8 and A9 and the layout plan revised. Changes are listed in `DESIGN.md` §12. Revision 6, 2026-12-22: the review of revision 5 applied except F14 (declined, OD-Q9): E10's rows move into the Issues section after the facets; every query receipt shows in E7.6; E1 and E2 take macOS text-style sizes and E1 sits in a `safeAreaBar` above the form; "Undo" becomes "Put back query"; the section "Updates" becomes "Refresh"; actions A3, A7 and A8 and the layout plan revised. Changes are listed in `DESIGN.md` §12. Revision 5, 2026-12-22: E7 becomes the visual issue builder ("Start from", facets, the query receipt); E10 becomes "your searches in Jira" (paste, Edit in Jira, the collapsed Advanced field); actions re-scoped (owner decisions OD-Q1 to OD-Q8, OD-S1 in `FRAME.md`)
**Contract placement:** sidecar (`CONTRACT.md`); a `/* */` wrapper goes at the top of the settings view file when built.

## Assigned hand

Second of two hands drawn in one `roll --mode operate` command, assignment fixed before drawing (first to `menu-bar-popover`, second to `settings`). Kept unchanged in revision 5.

| Layer | Assigned id | Name | Law carried into the surface |
| --- | --- | --- | --- |
| Organizing axis | `exception-feed` | Exception Feed | Organized around deviations from a working connection: the status block lists what is wrong, ordered by what blocks sync first (site, then sign-in, then the query). Section order stays stable (Apple: people rely on a stable settings interface); the exceptions point into it. Inside the Issues section the same law holds: the builder shows only what deviates from a plain set of filters (a condition it cannot show, a missing restriction, Jira's rejection), each as one row with one way to fix it. |
| Depth strategy | `overview-and-drill` | Overview And Drill | The status block answers Q1 completely; each exception has one direct path into the field that fixes it. The facet rows are the overview of the query; the multi-select lists, the Advanced field and "Edit in Jira" are the drills, each one level deep. |
| Framing | `status-first` | Status First | The window opens on a direct judgment against the target (connected and syncing). No measurable state means unknown, never healthy: before the first check it says "Not checked yet", not "Connected"; a query Jira has not checked is "Saved", never "Accepted". |
| Direction | `bbc-ceefax-level-one` | BBC Ceefax Level One | Skeleton only: a fixed status header that stays at the top, category straps (the section headers), explicit receipt state ("Checking acme.atlassian.net…" then E1 "Connected to acme.atlassian.net" with "Checked 12:04" beside the button; "Checking with Jira…" then "Jira accepts this query."), and labels on every link. The clothes (black field, teletext palette, block type) are not carried: native settings conventions own ground, controls and colour (`MODE-09`). |

**Reproduction key and generation:** `cns-ghj4ft77/0`
**Roll method:** script
**Rejected reroll history:** none

## Zone map

| Zone | Heading in the user's words | Questions | Elements | Object | Order rationale |
| --- | --- | --- | --- | --- | --- |
| S | Is JiraBar syncing? | Q1, Q5 | E1, E2, E3 | Connection | Status first: the judgment, then its time, then the fixes |
| C | Your Jira site and sign-in | Q2, Q3, Q8 | E4, E5, E6 | Connection, Credential | Site before sign-in: the credential is checked against the site |
| Q | Which issues, and how often | Q4, Q6, Q7, Q9, Q10, Q11 | E7, E8, E9, E10 | Query, Facet catalogue, Search link, Schedule | Needs a working sign-in to load its lists; picking leads, the ways in from Jira follow, the hand-written query is last and closed |

Zone headings are structure labels; rendered section headers are "Jira site", "Sign-in", "Issues", "Refresh" (`HON-06`). Zone Q renders as the last two sections: "Issues" holds the whole Query object (the builder, its receipts, paste, "Edit in Jira", "Advanced") and the limit, as consecutive system section groups under one header; "Refresh" holds the interval.

## Hierarchy table

| ID | Element | Answers question | Tier | Devices and points | Position or disclosure | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | Connection judgment: symbol plus one sentence ("Connected to acme.atlassian.net") | Q1 | P0 | position 2 + size 2 (`.title2`, 17 pt, against the 13 pt body and section headers) + whitespace 1 = 5 | top of the window in a `safeAreaBar` above the form, never scrolls | The only element that says the window can be closed, and the window's one anchor (OD-V1); at most two lines, `{site}` the host only |
| E2 | The synced query's count and the last successful update ("12 issues · updated 2 min ago"), or "Your changes apply at the next refresh · updated {age}" | Q5 | P2 | 0 (`.callout`, 12 pt, secondary) | under E1 | Same source as the compact window's sync rail and the same terms (OD-V1); names only the query the last sync ran |
| E3 | Fix links, one per exception, in blocking order ("Edit site", "Edit sign-in", "Edit query", "Add username") | Q5 | P2 | weight 1 (link) | under E2, only when something fails | Each focuses the field that fixes it |
| E4 | Jira site: Cloud or Server picker; org name or Server URL | Q2 | P1 | enclosure 1 + weight 1 | section "Jira site" | Existing labels kept; the address saves on Return only (OD-Q14) |
| E5 | Sign-in: email or username, token or password, auth type (Server), "Check connection", Keychain note | Q3 | P1 | enclosure 1 + weight 1 | section "Sign-in" | The check's time beside the button ("Checked 12:04"); the verdict is E1's |
| E6 | Token help link | Q8 | P3 | 0 | footnote under the token field (Cloud) or the auth type (Server) | Existing copy |
| E7 | Which issues: the builder. Its parts, in order: E7.1 "Start from" pop-up (the four presets, then the starred saved filters); E7.2 Assigned to (segmented) and Status (pop-up); E7.3 Projects, Issue types, Priority (multi-select, loaded from Jira); E7.4 Due (pop-up) and the switches Watching, Reported by me, Updated in the last 7 days; E7.5 exception rows, shown only when they apply: the saved filter in use, conditions the filters cannot show, "can't be shown as filters", "needs a filter"; E7.6 the query receipt: every receipt for a change made in this window (a replacement and what it replaced, a paste, an Advanced edit, "Put back query", Jira's check) | Q4, Q9, Q10 | P1 | enclosure 1 + weight 1 (the section); E7.5 and E7.6 lead lines, Jira's messages and JQL text at `.callout` (12 pt), explanation lines at footnote weight (F13) | section "Issues": E7.1 and E7.2 in the first group (the saved-filter status line, when shown, under E7.1), E7.3 in the second, E7.4 in the third (OD-Q9: all visible, grouped by spacing), then E7.5, then E7.6 | Every value is a native control; nothing in it requires typing JQL (OD-Q1). E7.5 and E7.6 carry the Exception Feed law inside the section |
| E8 | Issue limit ("Issue limit · 10 issues") | Q7 | P2 | enclosure 1 | section "Issues", last group | Whole number of 1 or more |
| E9 | Refresh interval ("Refresh every · 5 minutes") | Q6 | P2 | enclosure 1 | section "Refresh" | Existing values; one term for the refresh (OD-V1) |
| E10 | Your searches in Jira: E10.1 "From a Jira link or query" with the system Paste button (its footnote always visible; its receipts show in E7.6); E10.2 "Edit in Jira"; E10.3 "Advanced" disclosure (collapsed) holding the editable JQL field | Q10, Q11 | P3 | 0 (rows at footnote weight; the disclosure closed) | section "Issues", the group after E7.6 and before the limit | Advanced opens by itself only when the query cannot be shown as filters (OD-Q6) |

## Action table

| ID | Action | Scope | Tier | Treatment | Risk | Label | Disabled rule | Loading | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Check the site, credential and query | S1 | primary | prominent system button (the window's only one), Return when a sign-in field is focused | safe | Check connection | enabled whenever fields are non-empty; with an empty required field it stays enabled and the result names the empty field (`ACT-17`); pressing it first saves an unsaved site or Jira URL draft, so it checks what the person typed | label becomes "Checking…" at the same width; E1 reads "Checking acme.atlassian.net…"; second press ignored; afterwards the line beside it reads only "Checked {time}" (F5) | trailing, last row of "Sign-in" |
| A2 | Fill the builder from a preset or a starred saved filter | S2 | secondary | system pop-up button (`Picker`, selection only); shows the preset or filter the builder matches, or "Custom" | reversible: the receipt names what it replaced, and "Put back query" restores it until the window closes | Start from | always enabled; its menu holds only choices: the saved filters' loading, failed and waiting states are one status line under the row, with "Try again" (A8) where it applies (F9) | the status line under the row reads "Loading saved filters…" when loading takes longer than one second | first row of "Issues" |
| A3 | Fill the builder from a pasted Jira link or JQL | S2 | secondary | the system `PasteButton` (reads the clipboard only when clicked; a user-originated paste, so it never raises a pasteboard access alert) | reversible: the receipt names what it replaced, and "Put back query" | Paste | always enabled: on macOS the system does not dim it for an empty clipboard (Apple). Its handler runs only with text (A40), so the row's footnote saying what to copy stays visible at all times; white-space-only text gets the "No text on the clipboard" receipt (`ACT-17`) | none (reads locally, never fetches the link) | trailing on the "From a Jira link or query" row |
| A4 | Open the Atlassian API token page | S3 | tertiary | link | safe | Get API token | Cloud only; hidden for Server | none | footnote under the token field |
| A5 | Open the current query in Jira's issue search | S3 | tertiary | link with the system "opens in browser" arrow | safe | Edit in Jira | enabled; with no valid site, pressing it says "Add your Jira site first." under the row | none | "Edit in Jira" row, in the Issues section's group of ways in from Jira |
| A6 | Stop using the saved filter | S3 | tertiary | borderless button on the saved-filter row | reversible: pick the filter again from "Start from" | Remove saved filter | shown only while a saved filter is in use | none (writes at once) | trailing on the saved-filter row |
| A7 | Put back the query as it was before the most recent replacement | S4 | overflow (exists only beside the receipt) | borderless button, 24 pt minimum hit area; accessibility label "Put back previous query" | safe | Put back query | shown from the first replacement (a preset, saved filter, paste, "Use My open issues" or an Advanced edit saved with Return, F8) in this window until the window closes, through later facet changes; each press restores the text from before the most recent remaining replacement, and the button goes when none remain (focus then moves to "Start from") | none (writes at once) | trailing in E7.6 |
| A8 | Reload a facet list or saved filter that failed | S4 | overflow (exists only in a failed or unreachable list) | bordered small button, 24 pt minimum hit area | safe | Try again | shown only when the list failed (server error) or the site could not be reached | the list returns to "Loading…" | inside the multi-select list, the saved-filter status line under "Start from", or the saved-filter row |
| A9 | Replace a query the filters cannot show with "My open issues" | S4 | overflow (exists only in that state) | borderless button on the "can't be shown as filters" row, 24 pt minimum hit area | reversible: the receipt names the replaced query in full, and "Put back query" | Use My open issues | shown only when the query cannot be shown as filters | none (writes at once; focus then moves to "Start from") | trailing on that row |

## Layout and state plan

**Target viewport or medium:** one `NSWindow` titled "JiraBar Settings", titled and closable only (minimize and zoom dimmed, per Apple's settings guidance), not resizable, width 500 pt, height to content up to the screen's visible height, then the form scrolls under the fixed status block. Grouped `Form`; the status block is not a form section: it is the form's `safeAreaBar(edge: .top)` (macOS 26), so it stays put while the form scrolls under it behind the system's hard scroll edge effect.
**Reading order and P0 placement:** status block (E1 to E3) → Jira site → Sign-in → Issues (facets, exception rows, receipt, the ways in from Jira, limit) → Refresh. Tab order follows it.
**Default disclosure:** all sections open; all nine facets visible (OD-Q9); Server-only and basic-auth fields appear only for their mode (existing behaviour). "Advanced" is collapsed every time Settings opens, except when the stored query cannot be shown as filters, when it opens expanded. Multi-select lists open in a popover on request. Exception rows (E7.5) and the receipt (E7.6) appear only when they apply.
**Responsive priority behavior:** fixed-width window; at the largest text size the form grows taller and scrolls, and the status block keeps its top position. Long selection summaries truncate in the middle of the row value with the full list as the accessibility value and tooltip.
**Data regions and freshness budgets:** the status block reads the same snapshot state as the compact window, including its freshness budget (`menu-bar-popover` `FreshnessPolicy`) and its precedence, with rate limited and unreadable responses as failure causes (F4); "Check connection" refreshes it. The facet lists and the save check run only for a trusted configuration: one unchanged since launch, or one a "Check connection" or a sync has succeeded with. They load when Settings opens with one, and after a successful check or sync following any change to it, never on the change itself. They live only while the window is open (P12).
**Commit and close:** the site, Jira URL and Advanced fields edit drafts that save on Return (the site fields also on "Check connection"); Esc never closes the window; closing discards unsaved drafts and then runs the close refresh with the saved values, also for a saved configuration no check has succeeded with (OD-Q14).
**Required empty, loading, partial, stale, error, no-permission, and overflow behavior:** full table in `DESIGN.md` §3.

## Deleted or deferred

| Item | Deleted or deferred | Why |
| --- | --- | --- |
| Centered form with spacers | deleted | grouped form is the system settings layout |
| Icon-only Test result | deleted | replaced by a text judgment with time; the symbol stays as a companion |
| Window title "Preferences" | replaced | "JiraBar Settings" |
| Toolbar panes | not used | one pane of four sections; Apple: no multiple panes means the title "App Name Settings" |
| Remove credentials control | deferred | not in the current product; no evidence |
| Launch at login | deferred | not in the current product; no evidence |
| An empty query as a setup problem | deleted | an empty query runs "My open issues" (OD-Q7) |
| "Find issues with: Filters / JQL" switch | deleted | raw JQL is never a peer mode (OD-Q6) |
| Fixed "Assigned to: You" row | deleted | Assigned to is a facet (OD-Q2) |
| Sort by filter | deleted | not among the owner's facets; the builder sorts newest updated first and keeps any other sort it reads (OD-Q11) |
| "Preview in Jira" | replaced | "Edit in Jira" (OD-Q5) |
| Match count in the query result and the check result | deleted | the owner declined a live count |
| "Replace your JQL query?" alert | deleted | a replacement applies at once with a receipt that names what it replaced, and "Put back query" (`ACT-18`) |
| Status categories loaded from Jira | not used | the Status choices are fixed by OD-Q2; `/statuscategory` (P24) is not needed unless A39 fails on Cloud |
| "Undo" label | replaced (revision 6) | "Put back query": names its object (`ACT-05`) and stays until the window closes |
| "Jira search" section header | deleted (revision 6) | its rows are the Issues section's group after the receipt, so every way of changing the query and every receipt share one section (`IA-02`) |
| "Updates" section header | replaced (revision 6) | "Refresh": "updated" now names only the issue field and the last update (`CONT-03`) |
| Sentence-style limit and interval rows | replaced (revision 6) | "Issue limit" and "Check every" (revision 7: "Refresh every") with trailing controls on the form's label column (`COMP-17`) |
| 0.5 s debounce on the site and Jira URL fields | replaced (revision 6) | they save on Return or when focus leaves the field, and nothing automatic is sent to an unchecked site (X3) |
| "More filters" disclosure (review F14) | declined by the owner (OD-Q9) | all nine facets stay visible; three groups of 3, 3 and 4 rows carry the density |
| Esc to close the window | deleted (revision 7) | Settings closes with ⌘W or the close button, as standard; Esc closed it on a half-typed address and sent the credential there (review F3, OD-Q14) |
| Saving the site and Advanced fields when focus leaves them | replaced (revision 7) | they save on Return only; closing a window always ends editing, so a focus-loss save would save on close (OD-Q14) |
| The verdict beside "Check connection" ("Connected · 12:04") | replaced (revision 7) | "Checked 12:04": E1 alone gives the verdict (`IA-07`, review F5) |
| "Start over" label | replaced (revision 7) | "Use My open issues" names what it does (`ACT-05`, review F15) |
| Status and "Try again" items inside the "Start from" menu | moved (revision 7) | a `Picker` only selects; the saved filters' load states are a status line under the row (`COMP-12`, review F9) |
| Rate limited as its own precedence state (5) | replaced (revision 7) | a failure cause under failed past budget and failed within budget, as in the issue window's proposed order (review F4) |
| `info.circle` on the as-written row; the "No saved filters" line; "Opens this search in Jira." | deleted (revision 7) | the shared visual language: no decorative symbols, no permanent line for an empty list, no sentence that repeats its label (OD-V1) |

## Canonical contract

Identical to `.considered/settings/CONTRACT.md`.

```text
CONSIDERED-CONTRACT v1
THESIS:     Settings opens with a plain judgment of whether JiraBar is syncing and what to fix, then lets the developer choose their issues by picking presets, saved filters and facets, never by writing a query; it refuses a bare form whose only feedback is an unlabeled icon and whose way in is a JQL box.
DECISION:   The developer decides whether JiraBar is connected to the right site with an accepted credential and shows the issues they mean, chosen by picking, within a few minutes at setup or after a sync problem; being wrong costs an empty or wrong list or a token pasted where it should not go.
MODE:       operate
QUESTIONS:
  Q1 [P0] Is JiraBar connected and syncing my issues? -> S
  Q2 [P1] Which Jira site am I connecting to? -> C
  Q3 [P1] Does Jira accept my sign-in, and where is it kept? -> C
  Q4 [P1] Which issues will it show? -> Q
  Q5 [P2] What do I fix when it is not working? -> S
  Q6 [P2] How often does it check Jira? -> Q
  Q7 [P2] How many issues does it show? -> Q
  Q8 [P3] Where do I get a token? -> C
  Q9 [P2] Does Jira accept the issues I picked? -> Q
  Q10 [P3] Can I use a search I already have in Jira? -> Q
  Q11 [P3] What exactly does JiraBar ask Jira for? -> Q
ZONES:
  S "Is JiraBar syncing?" :: Q1,Q5 :: E1,E2,E3
  C "Your Jira site and sign-in" :: Q2,Q3,Q8 :: E4,E5,E6
  Q "Which issues, and how often" :: Q4,Q6,Q7,Q9,Q10,Q11 :: E7,E8,E9,E10
HIERARCHY:
  P0 E1 - the connection judgment is the only thing that tells the developer they can close the window, and every field exists to change it
  P1 E4, E5, E7
  P2 E2, E3, E8, E9
  P3 E6, E10
  P4 chrome: window title, close button, section headers, field footnotes
ACTIONS:
  S1 primary "Check connection" safe
  S2 secondary "Start from" reversible
  S2 secondary "Paste" reversible
  S3 tertiary "Get API token" safe
  S3 tertiary "Edit in Jira" safe
  S3 tertiary "Remove saved filter" reversible
  S4 overflow "Put back query" safe
  S4 overflow "Try again" safe
  S4 overflow "Use My open issues" reversible
DELETED:    centered form with spacers - the grouped form is the system settings layout; icon-only Test result - replaced by a text judgment with a time; Preferences window title - macOS names this window App Name Settings; an empty query as a setup problem - an empty query runs My open issues (OD-Q7); Filters or JQL switch - raw JQL lives only under a collapsed Advanced disclosure (OD-Q6); fixed Assigned to You row - Assigned to is a facet (OD-Q2); Sort by filter - not an owner facet, the builder sorts newest updated first; Preview in Jira - replaced by Edit in Jira (OD-Q5); live match count - declined by the owner; Replace Query alert - a replacement applies with a receipt that names what it replaced, and Put back query; Undo label - replaced by Put back query, which names its object and stays until the window closes; Jira search section header - its rows join the Issues section after the filters; Updates section header - renamed Refresh, so updated names only the issue field and the last update; Esc to close the window - Settings closes with the standard close command or button and discards an edit not saved with Return; verdict beside Check connection - that line shows only the time of the check, and the status line alone gives the verdict; Start over label - replaced by Use My open issues, which names what it does
ROLL:       exception-feed, overview-and-drill, status-first, bbc-ceefax-level-one, cns-ghj4ft77/0
```

## Principles Applied

### Choosing issues

- COMP-15 (presets before pickers): "Start from" is the first row of the Issues section; one choice sets every facet, so most people never touch a facet.
- IA-22 (three to five global filters): the owner keeps all nine facets visible (OD-Q9; the "More filters" disclosure is declined). Density is carried by grouping and spacing only: three system section groups under the one "Issues" header, "Start from" with Assigned to and Status (3 rows, what every preset sets), the three lists loaded from Jira (3 rows), Due with the three switches (4 rows), each within the 3 to 7 group size. The presets carry the short path.
- IA-02 (group by question and object): every way of changing the query (facets, paste, "Edit in Jira", Advanced) and every receipt for it share the Issues section, so a cause and its effect are never in different sections.
- IA-23 (active filters shown as content): every row's value names its selection ("Mobile App and 2 more", "Any priority"); "Start from" names the preset or saved filter the facets match, or "Custom"; a saved filter in use gets its own row with "Remove saved filter".
- IA-24 (deliberate defaults): the default state is "My open issues" and writes `""` (OD-Q3, OD-Q7, OD-S1).
- ACT-20 (toggles are state): Watching, Reported by me and Updated in the last 7 days are switches because each takes complete effect on flip (writes the query at once).
- CONT-06 (controls carry their consequences): "Next 7 days" carries "Includes overdue issues." (OD-Q8); the limit carries "“Needs you” checks only the issues shown."; the builder's footnote states its sort ("Newest updated first.").

### Replacing and recovering

- ACT-18 and ACT-19 (optimistic with undo; confirmation content): a preset, saved filter, paste, "Use My open issues" or an Advanced edit saved with Return applies at once; its receipt names what it replaced, by name when the replaced query was a preset or saved filter and in full otherwise ("Replaced your query: assignee = currentUser() OR reporter = currentUser() …", never cut), and "Put back query" stays until the window closes, through later facet changes.
- ACT-05 (verb plus object): "Put back query" replaces the object-less "Undo"; "Use My open issues" replaces "Start over" (four words, because its object is the owner's three-word preset name; a shorter label would hide which query it uses).
- STATE-03 (errors are actionable): a rejected token, unreachable site, invalid site, rejected query, failed list, unreachable list, a saved filter that is gone or cannot load, and another site's link each name the cause and the field or action that fixes it; one failure class per cause (a timeout is always "can't reach"). A Jira server error says there is nothing to change and that JiraBar tries again at the next refresh; a receipt Jira could not check says when it is checked again. Jira's own messages are shown, every one, for a rejected query (owner).
- STATE-01 (every state specified): the status block has one precedence that mirrors the issue window's, including refreshing and stale, with rate limited and unreadable responses as failure causes; "Not checked yet" lasts only until a check or sync is tried; "updated {age}" stays in every state except Not set up.
- HON-01 and HON-04 (outcome copy states what the system verifiably did): a change reads "Saved" until Jira answers; "Jira accepts this query." appears only after a successful check; the status block names only the query the last sync ran, and says "Your changes apply at the next refresh" until a sync runs the stored one (OD-Q13); "Raise the limit" appears only when the limit is what stopped the list.
- CONT-03 (one word per concept, shared with the issue window, OD-V1): "Updated {age}" is the fetch time; "Refresh" is the sync ("Refresh every", "Refreshing…"); "check" is only Jira's check of the settings ("Check connection", "Checked {time}"); "updated" elsewhere is the issue field the owner named.
- COMP-14 (no nested overlays): the multi-select popover opens nothing further; no alert sheets remain on this surface.

### Platform and access

- FORM-02 (no step is a dead end): closing the window is always available; values save as they change, except the site, Jira URL and Advanced drafts, which save on Return and say "Not saved. Press Return to save it." until then; the status block says what still blocks sync.
- FORM-03 (inputs look like inputs): native bordered text, secure and search fields in a grouped form.
- ACT-17 (never disable silently): "Check connection" and "Edit in Jira" stay enabled and explain on press (pressed while rate limited, "Check connection" sends nothing and E1 and E2 already say when JiraBar tries again); "Paste" is never dimmed on macOS, its footnote saying what to copy is always visible, and text that is only white space gets its own receipt.
- COMP-17 (alignment discipline): every row has a leading label and a trailing control, including "Issue limit" and "Refresh every".
- HIER-04 (encoding budget): E1 is `.title2` (17 pt) against the 13 pt body and bold 13 pt section headers, so its size step is real on macOS, where `.headline` is the body size.
- COMP-19 (native controls wear the theme): system controls only (segmented control, pop-up buttons, switches, popovers, `PasteButton`, `DisclosureGroup`); the fixed status block is a `safeAreaBar` with the system's hard scroll edge effect; no custom field chrome, no hand-made glass.
- A11Y-06, A11Y-07, A11Y-08 and A11Y-11: every borderless trailing button has a 24 pt minimum hit area; every control is reachable in reading order, and focus moves to "Start from" when the focused control removes itself; list loads, failures, receipts, Jira's check, the "needs a filter" row, Limit invalid, Keychain write failed, Site invalid and "Not saved" are announced once each; E1 is h1 and the section headers h2; "Put back query" reads "Put back previous query".
- HON-01 and X3: a half-typed address is never saved (Return only, discarded on close, no Esc-to-close), and every refresh reads saved values only; while Settings is open, no automatic credentialed request (facet lists, identity probe, save check, timer refresh) goes to a changed configuration until "Check connection" or a sync has succeeded with it; closing Settings refreshes the saved configuration (OD-Q14).
- MODE-09 and MODE-10: native settings conventions own the window; the dealt direction lands as the fixed status header and the explicit receipt lines.
- HON-01: the Keychain note states only P14 facts; list behaviour states only P21 to P27 facts.

### Shared visual language (OD-V1)

- One anchor: E1 is the only `.title2` line and "Check connection" the only prominent button; nothing else is larger than the body.
- Whitespace, not boxes: the only containers are the grouped form's system section groups; exception rows and receipts are plain lines; no custom outlines, backgrounds or nested cards.
- Headers: "Jira site", "Sign-in", "Issues", "Refresh", sentence case, bold system header, no count (E2's count is the only count), no icon, no all caps.
- Rows: one line per facet and setting; `.secondary` text only for times, causes and explanations that change a row's meaning.
- Colour: `.red` only for errors (action-needed E1 symbols, inline field errors, Jira's rejection, "needs a filter"); `.secondary` symbols for every other state; accent only on "Check connection" and selection; no green.
- Materials: native controls and system materials only; the status block's fallback is the system bar material, never an opaque custom colour; no Things branding.
- Density: the nine facets stay visible (OD-Q9) and JQL stays under Advanced (OD-Q6); density is re-checked only through grouping and spacing (`DESIGN.md` §2.2, §2.7).

## Structure exit

- [x] Every zone answers ranked questions and has 3 to 7 distinct elements.
- [x] Exactly one P0 and three to five P1 elements are declared.
- [x] P4 chrome is explicitly demoted.
- [x] Every action has scope, tier, risk, and state behavior.
- [x] Contract is valid in its wrapper or sidecar form.
````

### Canonical contract (`.considered/settings/CONTRACT.md`, SHA-256 `c48e79a64caca49fa1cfc6ea3f8e02764b2f9953ed059eead574788bf586d984`)

````text
CONSIDERED-CONTRACT v1
THESIS:     Settings opens with a plain judgment of whether JiraBar is syncing and what to fix, then lets the developer choose their issues by picking presets, saved filters and facets, never by writing a query; it refuses a bare form whose only feedback is an unlabeled icon and whose way in is a JQL box.
DECISION:   The developer decides whether JiraBar is connected to the right site with an accepted credential and shows the issues they mean, chosen by picking, within a few minutes at setup or after a sync problem; being wrong costs an empty or wrong list or a token pasted where it should not go.
MODE:       operate
QUESTIONS:
  Q1 [P0] Is JiraBar connected and syncing my issues? -> S
  Q2 [P1] Which Jira site am I connecting to? -> C
  Q3 [P1] Does Jira accept my sign-in, and where is it kept? -> C
  Q4 [P1] Which issues will it show? -> Q
  Q5 [P2] What do I fix when it is not working? -> S
  Q6 [P2] How often does it check Jira? -> Q
  Q7 [P2] How many issues does it show? -> Q
  Q8 [P3] Where do I get a token? -> C
  Q9 [P2] Does Jira accept the issues I picked? -> Q
  Q10 [P3] Can I use a search I already have in Jira? -> Q
  Q11 [P3] What exactly does JiraBar ask Jira for? -> Q
ZONES:
  S "Is JiraBar syncing?" :: Q1,Q5 :: E1,E2,E3
  C "Your Jira site and sign-in" :: Q2,Q3,Q8 :: E4,E5,E6
  Q "Which issues, and how often" :: Q4,Q6,Q7,Q9,Q10,Q11 :: E7,E8,E9,E10
HIERARCHY:
  P0 E1 - the connection judgment is the only thing that tells the developer they can close the window, and every field exists to change it
  P1 E4, E5, E7
  P2 E2, E3, E8, E9
  P3 E6, E10
  P4 chrome: window title, close button, section headers, field footnotes
ACTIONS:
  S1 primary "Check connection" safe
  S2 secondary "Start from" reversible
  S2 secondary "Paste" reversible
  S3 tertiary "Get API token" safe
  S3 tertiary "Edit in Jira" safe
  S3 tertiary "Remove saved filter" reversible
  S4 overflow "Put back query" safe
  S4 overflow "Try again" safe
  S4 overflow "Use My open issues" reversible
DELETED:    centered form with spacers - the grouped form is the system settings layout; icon-only Test result - replaced by a text judgment with a time; Preferences window title - macOS names this window App Name Settings; an empty query as a setup problem - an empty query runs My open issues (OD-Q7); Filters or JQL switch - raw JQL lives only under a collapsed Advanced disclosure (OD-Q6); fixed Assigned to You row - Assigned to is a facet (OD-Q2); Sort by filter - not an owner facet, the builder sorts newest updated first; Preview in Jira - replaced by Edit in Jira (OD-Q5); live match count - declined by the owner; Replace Query alert - a replacement applies with a receipt that names what it replaced, and Put back query; Undo label - replaced by Put back query, which names its object and stays until the window closes; Jira search section header - its rows join the Issues section after the filters; Updates section header - renamed Refresh, so updated names only the issue field and the last update; Esc to close the window - Settings closes with the standard close command or button and discards an edit not saved with Return; verdict beside Check connection - that line shows only the time of the check, and the status line alone gives the verdict; Start over label - replaced by Use My open issues, which names what it does
ROLL:       exception-feed, overview-and-drill, status-first, bbc-ceefax-level-one, cns-ghj4ft77/0
````

### Cross-surface facts (snapshot from `.considered/menu-bar-popover/FRAME.md` as committed at `HEAD`, SHA-256 `52c5d86d26c581ebd49f0a7789b3e3d2a16fa6c7ce22bc9b6de656ae424f6b5a`)

The artifact cites the issue window (`menu-bar-popover`) for the shared sync state, the account-not-confirmed condition, offline recovery and the Help destination. These are that surface's owner decisions and the identity assumptions the artifact's "account not confirmed" state rests on, copied verbatim. They are facts for `JOB-12`, not part of the artifact under review.

````text
## Owner decisions carried as constraints

| Owner decision | Treatment in this surface |
| --- | --- |
| Never blank (old content until new is ready) | kept: the window renders the cached snapshot first and swaps in one step |
| Update notice stays last | kept: last row of the window and last item of the secondary-click menu |
| Restored original "project" icon (and the "hash" icon) | kept in the selected-issue detail metadata line |
| No repeated notifications (same look) | kept: `NotificationGate` unchanged; no new notification types |
| Failed refresh keeps last good count and content | kept, and the age is now shown |
| "Unassigned" label | kept |
| No Dock icon | kept (`LSUIElement`) |
| Adaptive grey secondary text | kept: `secondaryLabelColor` / `.secondary` |
| Reuse open windows | kept for Settings and About |
| VoiceOver labels | kept and extended to every new element |
| ⌘, for Settings | kept inside the window and in the secondary-click menu |
| "N+" capped count | kept as the lower-bound marker on whatever count the status item shows |
| Row click opens the issue in the browser (current behaviour, not on the decisions list) | superseded by owner decision OD3 below |
| Total count in the status item (current behaviour) | superseded by owner decision OD1 below |

## Owner decisions, 2026-12-22

Source: owner decision interviews, 2026-12-22, `elicited (owner)` (relayed summaries; `JOBS.md` E9 holds the parts that answer RQ3 and RQ4). These are product decisions, recorded as constraints for this surface. OD1 to OD5 settle `DESIGN.md` §8 Q1 to Q5; OD6 to OD10 (second interview, after the review of revision 2) settle §8 Q6 to Q8 and the review's F4 and F13 choices. OD11 and OD12 (final owner decisions, 2026-12-22, `elicited (owner)`) settle §8 Q11 and Q10.

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD1 | The status item shows the needs-you count only, and the icon alone when nothing needs you. | `DESIGN.md` §2.5a. The variants for counts that cannot be trusted are settled by OD6 and OD7. |
| OD2 | "Needs you" = assigned to me AND not done AND (overdue OR due within the next 2 days OR priority High or Highest, or equivalent). Only issues assigned to the signed-in user count. | A5 (revised), A17, A18; `DESIGN.md` §2.5 |
| OD3 | A row click selects the issue and shows its detail. Return, double-click or "Open in Jira" opens it in the browser. | `DESIGN.md` §2.6; ledger S-3 |
| OD4 | "New" and "Changed" markers are passive, in the window only: no notifications and no status-item change. ("Changed" replaces the earlier "Updated", so it no longer collides with the fetch time "Updated 2 min ago".) | split above; `DESIGN.md` §2.7.6 |
| OD5 | The on-disk snapshot cache is approved: no credentials, inside the sandbox container, cleared on sign-out or account change. | A9 (revised); `DESIGN.md` §6.4, D5; ledger S-18 |
| OD6 | The status item uses the honest variants. The plain mark appears only when it is verified that nothing needs you. It dims while loading with no cache or when the data is stale, shows "0+" when the set is capped and none of the fetched issues qualifies, and shows "!" when the owner must act. | `DESIGN.md` §2.5a, §3; §8 Q6 resolved; ledger S-4 and S-19 |
| OD7 | Identity unknown: the status item is dimmed while JiraBar retries automatically. If it keeps failing, it changes to "!" and the window offers a sign-in remedy. | A17 (revised); `DESIGN.md` §2.5 retry policy, §2.5a, §3 |
| OD8 | Background offline failures are silent: no notification; the dimmed status item and the window's freshness line carry them. A user-clicked Refresh still always notifies. JiraBar recovers automatically when the network returns. | A22; `DESIGN.md` §2.7.3, §2.7.5; ledger S-7 and S-20 |
| OD9 | "Due within the next 2 days" means today, tomorrow and the day after, plus overdue. | A18 (confirmed); `DESIGN.md` §2.5; §8 Q8 resolved |
| OD10 | "JiraBar Help" opens `https://github.com/mamjed-cms/JiraBar#readme`. | `DESIGN.md` §2.1, §6.2 `Route.help`; §8 Q7 resolved; action A11 built |
| OD11 | The status item dims for an offline failure only once the data is past its freshness budget, never on the first failed refresh. | `DESIGN.md` §2.5a, §3 precedence (failed within budget stays undimmed; failed past budget dims); §8 Q11 resolved |
| OD12 | Top priorities are the Jira default names Highest, High, Blocker and Critical. Other names keep the lower-bound treatment. | A5 (confirmed); `DESIGN.md` §2.5, §2.5a; §8 Q10 resolved; ledger S-21 |

Assumptions (rows A17, A18, A23 only)

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A17 | (revised, revision 3; OD7) "Assigned to you" is decided without an extra request per refresh once the identity is known. Cloud: `assignee.accountId` equals the `accountId` from `GET /rest/api/3/myself` (P18), fetched at launch before the first search and on a site or credential change. Server/Data Center: `assignee.name` equals the `X-AUSERNAME` header of the same search response (P19), compared case-insensitively; when the header is absent, the configured username (`jiraServerUsername`, P20, A23) is used, and with no configured username `GET /rest/api/2/myself` (P20) is tried. The identity's digest is cached (A9), so a launch without network keeps it. While unknown, the probe re-runs before each refresh; after 3 consecutive refreshes whose search succeeded but whose probe failed, or at once when the Server answers `/myself` with 401 and gives no header, the account counts as not confirmed (`DESIGN.md` §2.5). Documented for Cloud and Data Center; assumed to hold on older Server releases. | A mismatch would hide the user's own issues from "Needs you"; a too-eager escalation would show "!" on a network blip, which is why only probes beside a successful search count. | Fixture capture per instance type, including one older Server release if available, phase 1; unit tests of the retry policy |
| A18 | (owner-confirmed, OD9) "Due within the next 2 days" (OD2) means a due date on or before today + 2 local calendar days: today, tomorrow and the day after, plus overdue. | None beyond the local-day reading (A5). | Confirmed by the owner, 2026-12-22 |
| A23 | On Server, when the response carries no `X-AUSERNAME`, the configured username (`jiraServerUsername`) equals the assignee's `name` (case-insensitive). | If the person signs in with an email or another login name, "Needs you" misses their issues. | Fixture capture on a Server with basic auth, phase 1 |
````

### Cross-surface design excerpts (verbatim lines from `.considered/menu-bar-popover/DESIGN.md` as committed at `HEAD`, SHA-256 `600da4d1731d3bbf9d0fbf64e75a8260228a595534181913b35a68ffbce15513`)

The artifact takes its status precedence and its freshness budget from the issue window (§3.1). These two passages of that surface's design are copied verbatim: the §3 precedence paragraph and the `FreshnessPolicy` row of its §6 domain table. They are facts for `JOB-12`, not part of the artifact under review.

````text
**Precedence (F6).** The sync rail and the status item show one sync condition at a time, the first that holds: (1) action needed: sign-in rejected, then query rejected, then invalid site, then account not confirmed; (2) unconfigured; (3) failed past budget: the latest attempt failed (offline, host unreachable, Jira server error or unreadable response) and the last success is older than the budget; (4) stale: the last success is older than the budget and the latest attempt did not fail (for example after sleep, before the wake refresh); (5) failed within budget: the same causes as (3) while the data is still inside the budget; (6) fresh. "Refreshing" adds progress in C1's frame to any of them. Capped ("+", the qualified "Needs you" header, E9) combines with any of them. (1) and (2) show "!"; (3) and (4) dim the status item; under (5) and (6) the count rules of §2.5a apply undimmed. A transient move outcome (4 s) replaces the rail line of (5) and (6) only; under (1) to (4) it is announced, and shown in the detail when the moved issue is still selected. `PopoverSummary` implements this order, and fixtures cover each pair that can hold together: stale + sign-in rejected, offline within budget + query rejected, offline within budget then past budget (one snapshot, two `now` values), server error within budget, capped + stale, capped + offline within budget, identity checking + stale, account not confirmed + capped.

| `FreshnessPolicy` | `budget(refreshMinutes:)` = max(2 × interval, 10 min); `evaluate(fetchedAt:now:refreshMinutes:)` → fresh or stale(age) | boundaries at 1, 5, 30, 1440 minutes; exactly at the budget; clock skew (future `fetchedAt`) treated as fresh-but-just-now |
````

### Evidence and limitations

| Evidence | Location or observation | Limitation |
| --- | --- | --- |
| Render or screenshot | none | Specification only: visual, responsive, contrast and render accessibility gates are `blocked`. |
| Source target | Current implementation: `feature/modernize`; app source last changed at commit `27a2c63` (no change to the settings window since revision 6's packet; the facts below re-read at `27a2c63`). `JiraBar/Views/PreferencesView.swift` is the window this artifact supersedes; its query field is `TextField("JQL Query:", text: $jql, prompt: Text(DefaultQuery.myOpenIssues))` with the footnote "Use advanced search in Jira to create a JQL query and then paste it here."; its Cloud org name and Server host fields are `DebounceTextField`s, and `JiraBar/Views/DebounceTextField.swift` sets `debounceSeconds = 0.5`. `JiraBar/Core/DefaultQuery.swift` defines `myOpenIssues = "assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC"` and `effective(_:)` (the stored query, or `myOpenIssues` when it is empty or white space). `JiraEndpoints.searchResultsURL(jql:)` builds `<base>/issues?jql=<encoded>`. The `jql` Defaults key is `Key<String>("jql", default: "")`; `maxResults` is `Key<String>("maxResults", default: "10")`. The search requests fields `id,assignee,summary,status,issuetype,project`. No source handles HTTP 429. The Preferences window has no Esc handler (no `cancelOperation` or `onExitCommand` in `PreferencesView`), and `AppDelegate.windowClosed(notification:)` calls `scheduleRefreshTimer()` when it closes, which refreshes at once (P2). No source implements the builder, the lists, paste, the drafts, the connection gate or the save check. | The artifact's builder, lists, receipts and states are unbuilt. |
| Contract lint | `node <skill-dir>/bin/considered.mjs contract .considered/settings/CONTRACT.md`, 2026-12-22, revision 7 (SHA-256 above): 0 blocking, 0 major, 1 minor: `ACT-05` S3 "Action label “Use My open issues” does not name a concise outcome. Use a verb plus object in three words or fewer." The label is four words because its object is the owner's three-word preset name (`STRUCTURE.md` ACT-05 note); the lead is left for the reviewer to judge. The copies in `STRUCTURE.md` and in this packet are byte-identical to `CONTRACT.md`. | Contract-internal consistency only. |
| Source lint | `node <skill-dir>/bin/considered.mjs lint .considered/settings/DESIGN.md`, 2026-12-22: "No supported source files found". | Not applicable to a Markdown specification. |
| Jobs lint | `node <skill-dir>/bin/considered.mjs jobs lint .considered/JOBS.md --fix-total`, 2026-12-22: 0 leads. `JOBS.md` is unchanged by revision 7. | Record is a hypothesis from owner interviews. |
| Accessibility or responsive check | none | Blocked: no render, no VoiceOver or keyboard run. |
| Jira API facts P21 to P26 | Read 2026-12-22 from Atlassian's published OpenAPI specifications: Jira Cloud platform REST v3 (`https://developer.atlassian.com/cloud/jira/platform/swagger-v3.v3.json`; operations `searchProjects`, `getIssueAllTypes`, `searchPriorities`, `getStatusCategories`, `getFavouriteFilters`, `getFilter`, `searchAndReconsileIssuesUsingJql`) and Jira Software Data Center REST 12.0.0 (`https://developer.atlassian.com/server/jira/platform/jira_software_dc_12000_swagger.v3.json`; `getAllProjects`, `searchForProjects`, `getIssueAllTypes`, `getPriorities`, `getStatusCategories`, `getFavouriteFilters`, `getFilter`, `search_1`). The reference pages named in each P row render these specifications. The Cloud `getStatusCategories` example lists a category named "In Progress". | Data Center 12.0 only; older Server releases are not checked. No endpoint has been called against a live site. |
| JQL facts P27 | Read 2026-12-22 from Atlassian's JQL references: Cloud fields, functions and operators (`https://support.atlassian.com/jira-software-cloud/docs/jql-fields/`, `…/jql-functions/`, `…/jql-operators/`) and Data Center 12.0 advanced-searching fields, functions and operators (`https://confluence.atlassian.com/jirasoftwareserver/advanced-searching-fields-reference-939938743.html`, `…-functions-reference-939938746.html`, `…-operators-reference-939938745.html`). | The Cloud fields reference has no status-category entry (it names only `statusCategory = Done`) and documents the project field as `space`; the artifact's `statusCategory = "To Do"` and `"In Progress"` on Cloud rest on A39, and `project` on Cloud on A30. No generated query has been run against a live Cloud or Server site. |
| Rate limiting P28 | Read 2026-12-22: `https://developer.atlassian.com/cloud/jira/platform/rate-limiting/` (Cloud: 429 Too Many Requests; respect `Retry-After`; example `Retry-After: 1`) and `https://confluence.atlassian.com/adminjiraserver/improving-instance-stability-with-rate-limiting-983794911.html` (Data Center with rate limiting on: 429; a `retry-after` header says how long to wait). | The header's unit and the 60 s fallback are assumptions (A41). No 429 has been captured. |
| macOS platform facts | Read 2026-12-22 on developer.apple.com: HIG Typography, macOS built-in text styles table (Title 2 Regular 17 pt; Title 3 Regular 15 pt; Headline Bold 13 pt; Body Regular 13 pt; Callout Regular 12 pt; Subheadline Regular 11 pt; Footnote Regular 10 pt) and "macOS doesn't support Dynamic Type"; SwiftUI `View.safeAreaBar(edge:alignment:spacing:content:)` with a `VerticalEdge` (macOS 26: "extends the edge effect of any scroll views affected by the inset safe area"); `View.scrollEdgeEffectStyle(_:for:)` and `ScrollEdgeEffectStyle.hard` (macOS 26: "a linear, nearly opaque boundary between pinned controls and scrolling content"); `View.safeAreaInset(edge:alignment:spacing:content:)` with a `VerticalEdge` (macOS 12); `PasteButton` ("validates and invalidates based on changes to the pasteboard on iOS, but not on macOS") and `PasteButton.init(payloadType:onPaste:)` (macOS 13; the handler is called "with at least one item of the specified `Transferable` type"); `NSPasteboard.AccessBehavior` (macOS 15.4; for `.ask` and `.alwaysDeny`, "access that is both user originated and paste related will always be allowed, and will not result in a notification"); `GroupedFormStyle` ("leading aligned labels and trailing aligned controls within visually grouped sections"). Revision 7 adds three platform behaviours not re-read in this revision: `ShapeStyle.bar` (the status block's fallback material), `accessibilityHeading(.h2)`, and that closing a window ends editing in its fields (A42). | Documentation reads only; how the hard edge effect renders over grouped sections, and what the Paste button does with an empty clipboard, need a render (A40). |

### Component and library evidence

Not applicable: the artifact uses system SwiftUI and AppKit controls only (`Form` with the grouped style, `Section`, `safeAreaBar`, `scrollEdgeEffectStyle`, `Picker` in segmented and pop-up styles, `Toggle` in switch and checkbox styles, `popover`, `PasteButton`, `DisclosureGroup`, `TextField`, `SecureField`, `NSWindow`); no component library is chosen. Revision 7 keeps `Picker` for selection only ("Start from") and binds the site, Jira URL and Advanced `TextField`s to drafts saved on `.onSubmit`.

## Steelman (`EVAL-16`)

The builder leaves this empty. The reviewer fills it after the structure pass: state the strongest structurally different alternative to the shipped hand, the case for it in its own best terms, and why the shipped structure still wins on this brief. If that case cannot be made, the alternative was never genuinely considered and the structure finding is at least S2.

```text
<strongest rejected alternative, its best case, and why the shipped structure survives it>
```

## Required reviewer output

Write `.considered/settings/REVIEW.json` from the considered skill's `assets/templates/REVIEW.json`, with `reviewPass` set to `follow-up`. Each finding must include ID, severity, rule, description, evidence, exact fix, and effort. End with the gate, weighted score if scorable, ordered fix list, working elements, and scope limitations. Record the artifact, contract and packet SHA-256 values you reviewed in `reviewValidity`. Combine with the check evidence via `node <skill-dir>/bin/considered.mjs gate <report.json...> --review .considered/settings/REVIEW.json`.
