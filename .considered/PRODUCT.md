# Product context

Captured by `init`. Product-level context shared by all surfaces. Surface reasoning lives in each `FRAME.md`.

**Status:** current
**Workspace root:** `.`
**Updated:** 2026-12-22
**Evidence checked:** `AGENTS.md`, `JiraBar/AppDelegate.swift`, `JiraBar/Jira/JiraClient.swift`, `JiraBar/Core/*.swift`, `JiraBar/Views/PreferencesView.swift`, `JiraBar/Views/AboutView.swift`, `JiraBar/Extensions/DefaultsExtensions.swift`, `JiraBar/JiraBar.entitlements`, git log of `feature/modernize`, owner handoff (owner decisions and owner quality brief, 2026-12-22), Atlassian's published REST OpenAPI specifications (Jira Cloud platform REST v2 and v3; Jira Software Data Center 12.0.0), read 2026-12-22 for P17 to P19; the Data Center REST v11002 reference, read 2026-12-22 for P20. No user research. People claims live only in `.considered/JOBS.md` (`record: hypothesis`).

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

## Brief-requested behaviour (owner quality brief, to be built)

These come from the owner's brief, not from the job record. Copy may state them once built.

| ID | Behaviour requested | Brief line |
| --- | --- | --- |
| R1 | A freshness promise: source, maximum age before misleading, and how the UI shows it; source-update time kept distinct from last successful fetch. | "freshness promise", "keep source-update time distinct from last successful fetch" |
| R2 | A full state inventory: preview, unconfigured, empty, loading, fresh, stale, offline with cache, unavailable without cache, auth required. | "state inventory" |
| R3 | Cached content renders first; the surface never blocks on the network. | "Render cached content first, never block on network" |
| R4 | Explicit labels such as "Needs you" and "Last updated"; monospaced digits for counts and times. | "explicit labels", "monospaced digits" |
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

**Register:** calm, factual, plain English, sentence case; states the next decision ("Sign in to sync", "Last updated 12 min ago").
**Never sounds or looks like:** an alarm, a notification centre, a dashboard of badges; a Jira web-app clone inside a popover.
**Anti-references:** loud red badges for routine counts; nested cards with outlines; hover-only controls; a false "You're all caught up" when the last refresh failed; colour-only status.
**Out of scope:** issue editing beyond workflow transitions, comments, creating issues in-app (stays a browser link), multi-account, widgets, Live Activities, history views, a daily report.

## Constraints

| Area | Known constraint | Evidence | Effect on design |
| --- | --- | --- | --- |
| Data | One JQL search per refresh; `maxResults` caps the set; no `updated`, `priority`, `duedate`, or `statusCategory` decoded today; JQL default is empty (unconfigured). | `JiraClient`, `JiraDtos`, `DefaultsExtensions` | Any ranking needs added fields in the same search; a capped set makes every count a lower bound. |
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
| A1 | The JQL the performer configures returns issues assigned to them. | Every row still shows its assignee (or "Unassigned"), so a wrong assumption misranks a row but never hides whose issue it is. | A "Needs you" signal on someone else's issue would mislead. Since the owner decision of 2026-12-22, `menu-bar-popover` checks the assignee itself (P18, P19), so this assumption now affects only which issues are listed, not what "Needs you" counts. | Desk: read the stored `jql` on the owner's machine (`JOBS.md` RQ2). |
| A2 | `duedate`, `priority`, `updated` and `status.statusCategory` are present on both Cloud and Server search responses when requested in `fields`. | They are standard Jira system fields in v2 and v3. | Ranking signals would be missing on one instance type. | Desk: one fixture capture per instance type in the prototype phase. |

## Blocking facts

None.
