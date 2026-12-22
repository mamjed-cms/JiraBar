# Considered review packet v1

Prepared by the build context on 2026-12-22 for revision 4 of the `settings` specification and frozen. It contains evidence, not a defense of the design. Every snapshot below is copied byte for byte from the workspace file named in its heading as of this date, with that file's SHA-256 at freeze time; the reviewer does not need those files, and must not request the builder's reasoning. A later revision of the artifact re-freezes this packet; it is never edited in place.

## Reviewer instructions

Review the artifact adversarially: find reasons it fails. Judge the artifact and evidence, not presumed intent. Do not request the builder's reasoning. Run the pass order and gate in the considered skill's `references/critique.md`, routing to `references/accessibility.md`, `references/states.md`, `references/actions.md`, `references/forms.md` and `references/hierarchy.md` only as findings require. Run every pass on the whole artifact; do not limit the review to what changed in revision 4. This is the first review of this surface: produce at least five findings including one S2 or higher, unless the review scope is explicitly blocked. Fill the steelman section below. Name what works so later fixes do not regress it.

No earlier review of `settings` exists. Reviews of the sibling surface `menu-bar-popover` exist in the workspace; they are not part of this packet: do not open them or use their findings. The cross-surface facts this artifact relies on are frozen below.

The job record is `record: hypothesis`: run `JOB-12` (every product behaviour the artifact states must trace to the Product context snapshot, to an owner decision in the Frame snapshot (`OD-Q1`, `OD-Q2`, `OD-Q3`, `OD-Q7`, `OD-S1`), or to a frozen `menu-bar-popover` owner decision (`OD1` to `OD12`) below, never to the job trace). Where the Product context and an owner decision disagree, the owner decision is the newer fact: `OD-Q7` (2026-12-22) replaces the Product context's Data constraint "JQL default is empty (unconfigured)", which predates it. The delivery is a specification with no render: mark visual, responsive, contrast and render accessibility gates `blocked`, never `pass`, and say so in `limitations`. Sample values in the artifact are illustrative.

## Review identity

**Surface id:** `settings`
**Review pass:** initial (revision 4)
**Fresh context:** to be set by the reviewer (`true` only if the reviewer has not seen the build conversation)
**Review scope:** `specification-only`
**Artifact under review:** `.considered/settings/DESIGN.md` (the whole file: §1 contract fields, §2 layout with §2.3 query filters, §3 state matrix, §4 copy, §5 accessibility, §6 architecture, §7 build placement, §8 supersession ledger, §9 outcomes, §10 limitations), SHA-256 `d8d55baaed864238a9949b1b6ae20d52ee8ccc98809922a5f153e5fd3f47a934` at freeze
**Preview or screenshot evidence:** unavailable: specification only; no settings source has been built from this artifact
**Contract placement:** sidecar (`.considered/settings/CONTRACT.md`); when built, the same block goes in a `/* */` comment at the top of the settings view file

## Frozen inputs

### Product context (snapshot of `.considered/PRODUCT.md`, SHA-256 `2ffa7494ac881dbf4cb2a4b52572eec8b827e46ab810e63edcf3f603b12e65d1`)

````text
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
````

### Frame (snapshot of `.considered/settings/FRAME.md`, SHA-256 `9264ab53a179aef64cacf1c2d928f2f736237971353750e348d100c31bd7c510`)

````text
# Frame

**Surface id:** `settings`
**Route:** `frame x operate x flow`
**Delivery:** specification
**Target:** `JiraBar/Views/PreferencesView.swift`, `AppDelegate.openPreferencesWindow`; specification-only, no source change
**Status:** ready
**Revision:** 4, 2026-12-22: query filters and presets (OD-Q1 to OD-Q3), the empty query runs "My open issues" (OD-Q7), no new storage (OD-S1)

## Job trace

**Record:** `hypothesis`
**Performer:** `J1`
**Job stage:** hire moment (setup), and Confirm when a sync problem sends the performer here
**Outcomes served:** `O3` (a connection that keeps data current, with its state visible); the rest is `not job-driven` (required to connect, `JOBS.md` scope ledger)
**jobs-score:** `6/12`
**Inherited assumptions:** `A1`, `A2` (`PRODUCT.md`), `A3` (`JOBS.md`)
**Anti-needs:** `X3` (credentials outside Keychain and the configured host), `X1` (noise)
**Arrival state (hypothesis):** At first launch, or after the compact window says the token or query was rejected, the developer opens Settings with their Jira site address and a token from their Atlassian or Jira profile at hand.
**Exit state:** so I can close Settings knowing JiraBar is syncing the right issues.
**Mode from job record:** hire (setup) would suggest `persuade`; overridden to `operate` because the performer already chose the client (`E6`) and the finish is a completed configuration, not a commitment.
**Break-stage P0 question:** the main job's break stage (Locate) is not on this surface. Its Confirm break (`E5`, trusting the data) is: Q1 asks whether JiraBar is syncing.

## Brief score

| # | Dimension | 0 | 1 | 2 | Score | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| PS1 | Human named | "users" | a role | a role with expertise level and context of use | 1 | J1 (hypothesis cap) |
| PS2 | Decision named | none | implied | explicit decision with a time budget | 2 | decision below; minutes at setup |
| PS3 | Consequence named | none | vague | specific cost of being wrong | 2 | empty or wrong list; X3 |
| PS4 | Frequency named | none | approximate | specific cadence and trigger | 1 | first launch, token rejection (hypothesis cap) |
| PS5 | Success measurable | none | subjective | observable behavior change or metric | 1 | O3 measure (hypothesis cap) |
| PS6 | Scope bounded | open ended | loosely bounded | explicit in and out of scope | 2 | the P10 settings only; no new settings beyond what the popover needs |
| PS7 | Constraints known | none | some | data, platform, performance, compliance, brand | 2 | Keychain only, Defaults keys fixed, HIG settings window rules |
| PS8 | Current state known | none | anecdotal | existing behavior, workaround, or prior art documented | 2 | `PRODUCT.md` P10, P11, P13, P14 from source |

**Total:** 13 / 16
**Gate:** proceed

## Decision

> The developer decides whether JiraBar is connected to the right Jira site, with a credential Jira accepts and a query that returns their issues, within a few minutes at setup or when a sync problem sends them here; being wrong costs an empty or wrong list, or a token pasted where it should not go.

**Human goal:** complete
**Observable finish:** the status block at the top reads connected, with an issue count and a recent update time, and the window closes.
**Current workaround or alternative artifact considered:** the current Preferences window (P10): Cloud or Server picker, fields, a Test button whose result is an icon.

## Mode and surface choice

**Mode:** operate
**Surface route:** flow
**Why this is one surface:** every field feeds one result, a working sync; the status block judges that result.
**Mode collision rejected or split:** About stays a separate window (deferred, unchanged). No account switching.
**Dashboard type:** not a dashboard

## Flow facts

| Need | Capture |
| --- | --- |
| Entry | First launch (the compact window's unconfigured state offers "Open Settings"); a sync problem line with an "Open Settings" button that opens Settings with the failing field focused; ⌘, or the gear in the compact window; the status item's secondary-click menu. Resumes with every saved value. |
| Primary job | a connection Jira accepts, returning the intended issues |
| Steps | one pane, four sections in dependency order: Jira site → Sign-in → Issues → Updates. Each section validates its own fields; the status block judges the whole. |
| Exit | close the window (⌘W or the close button). Closing reschedules the refresh timer and refreshes (P2). Nothing is lost on close: values are saved as typed. |
| Risk | privacy: the token. No destructive or irreversible action exists on this surface. |
| Draft behavior | autosave as typed (debounced text fields, existing `DebounceTextField`); secrets written to the Keychain on change (existing `@FromKeychain`); a filter or preset change writes the query to the existing `jql` key at once (OD-S1). No Save button, matching macOS settings windows. |

## Question inventory

| ID | Tier | Question | Decision it drives | Frequency | Default or disclosed | Outcome |
| --- | --- | --- | --- | --- | --- | --- |
| Q1 | P0 | Is JiraBar connected and syncing my issues? | close Settings, or fix something | every open | default | O3 |
| Q2 | P1 | Which Jira site am I connecting to? | enter or correct the site | setup | default | not job-driven: required to connect |
| Q3 | P1 | Does Jira accept my sign-in, and where is it kept? | paste a new token, or trust the stored one | setup, token expiry | default | constraint (security) |
| Q4 | P1 | Which issues will it show? | pick filters or a preset, or write JQL | setup, occasional | default | O3 |
| Q5 | P2 | What do I fix when it isn't working? | go to the failing field | on failure | default when failing | O3 |
| Q6 | P2 | How often does it check Jira? | change the interval | rare | default | O5 |
| Q7 | P2 | How many issues does it show? | change the limit | rare | default | O3 |
| Q8 | P3 | Where do I get a token? | open the token page | first setup | default footnote | not job-driven: setup help |

## Object model

| Object | Identity | Ranked attributes | States | Relationships | Actions |
| --- | --- | --- | --- | --- | --- |
| Connection | the site (`<org>.atlassian.net` or the Server URL) | instance type; credential state; last successful sync; issue count | not set up, checking, connected, sign-in rejected, site unreachable, site invalid, query rejected | uses one credential and one query | check connection |
| Credential | the account (email or username) | auth type (Cloud token, Server PAT, Server password); stored in Keychain | empty, saved, rejected | belongs to a connection | replace (paste), get a token (Cloud) |
| Query | the stored `jql` text; empty means "My open issues" (OD-Q7) | match count; returned count; limit | empty (runs "My open issues"), filters (one of the combinations the filters write), custom JQL, rejected by Jira (with Jira's message) | runs on the connection | choose filters, apply a preset, write JQL, preview in Jira |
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
| Query field with match result and "Preview in Jira" | Q4 | keep | turns the JQL hint into a checkable result; now the "JQL" side of the query choice |
| Query filters (Status, Due, Updated in the last 7 days, Sort by) | Q4 | keep (new) | owner decisions OD-Q1 to OD-Q3: the common queries without writing JQL |
| Presets menu | Q4 | keep (new), disclosed in a pull-down | OD-Q2 names the "Recently updated" preset; one choice sets every filter |
| Query sent to Jira (the filters' JQL, read-only) | Q4 | keep (new), P3 | states exactly what runs, so Preview in Jira and Jira's error messages make sense |
| Issue limit | Q7 | keep | existing `maxResults`, validated |
| Refresh interval | Q6 | keep | existing values |
| Token help link | Q8 | keep | existing footnote link (Cloud) |
| Centered form with spacers | layout | replace | grouped form, the system settings layout |
| Icon-only Test result | Q3 | replace | text result with time |
| Window title "Preferences" | chrome | replace | "JiraBar Settings" (macOS naming) |
| "Query missing" as a setup problem | Q1, Q5 | delete | an empty query runs "My open issues" (OD-Q7) |

## Owner decisions, 2026-12-22

Source: owner decision interview, 2026-12-22, `elicited (owner)`, relayed by the coordinator. These are product decisions, recorded as constraints for this surface. OD-Q7 was decided earlier the same day and is already built (`DefaultQuery`, commits `48bdedf` and `4ffc5be`).

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q1 | The Status filter offers "Unresolved" (`resolution = Unresolved`) alongside "To do", "In progress" and "Done", and "Unresolved" is the default. | `DESIGN.md` §2.3 Status; A26 |
| OD-Q2 | The filters add an "Updated in the last 7 days" switch. The "Recently updated" preset is: assigned to me, any status, updated in the last 7 days, newest first. | `DESIGN.md` §2.3 Updated switch, presets; "any status" requires an "Any status" choice in the Status filter |
| OD-Q3 | The Due filter's "Next 7 days" includes overdue issues: anything due on or before today + 7 days. "Overdue" stays as its own choice. This is the owner's choice; it differs from the recommendation made before the interview. Declined: "Next 7 days" as today to today + 7 only. | `DESIGN.md` §2.3 Due, with the footnote "Includes overdue issues."; A25 |
| OD-Q7 | An empty query runs "My open issues": `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC`. An empty query is not a setup problem. | `DESIGN.md` §2.3, §3 (no "query empty" problem; "Not set up" names only the site and the sign-in). Supersedes, for this surface, the `PRODUCT.md` Data constraint "JQL default is empty (unconfigured)". |
| OD-S1 | No new Defaults key and no encoding inside the query. The filters are derived from the existing `jql` key; empty means the OD-Q7 default. `AGENTS.md` storage rules stay as they are. | `DESIGN.md` §2.3 storage rules, §6; A27 |

## Assumptions

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A1 | Inherited from `PRODUCT.md`. | — | RQ2 |
| A13 | "Check connection" runs the existing credential probe (P11) and then one search with the current query and `maxResults=1` to read the match count (Server `total`; Cloud has no total, so the result reads "Your query returns issues" or "returns no issues" instead of a number). | Cloud cannot show a match count without an extra count call; copy never invents one. | Fixture capture, phase 1 |
| A14 | The issue limit accepts whole numbers of 1 or more; no upper bound is enforced or stated. | Jira caps results server-side; the capped notice covers it. | Desk: Jira docs per instance type |
| A15 | Opening Settings from a sync problem focuses the failing field (token, site, or query). | — | Slice check |
| A16 | The window stays AppKit-hosted (`NSWindow` + `NSHostingController`) instead of a SwiftUI `Settings` scene, so the existing reuse logic and the AppKit secondary-click menu keep working without moving to a SwiftUI `App` lifecycle. | A later lifecycle move can swap in `Settings`/`SettingsLink` without changing the view. | Decision record in `DESIGN.md` |
| A24 | The filters always mean issues assigned to you (`assignee = currentUser()`), shown as a fixed "Assigned to: You" row, not a control. Every owner-defined query (OD-Q2, OD-Q7) is assigned to me, and "Needs you" counts only your issues (`menu-bar-popover` OD2). Team or project queries use JQL. | A person who wants a team list must write JQL. | Owner check in the slice |
| A25 | Jira evaluates `startOfDay()`, `endOfDay("+7d")` and `-7d` on its side. Atlassian's functions reference defines them relative to "the current day" and names no time zone; JiraBar does not control which one Jira uses (the Jira user's profile or the server's). The issue window labels due dates by the Mac's local day. When the two differ, near midnight, "Overdue" and "Next 7 days" can include or miss an issue by one day compared with the issue window's labels. | Copy never promises a local-day boundary for the filters. | Fixture capture with the Mac and the Jira profile in different time zones |
| A26 | "Unresolved" (`resolution = Unresolved`) relies on the workflow setting a resolution when work is done. An issue moved to a done status without a resolution still matches "Unresolved", appears in the list, and is not counted by "Needs you" (which uses the status category). | Such issues stay listed until the workflow sets a resolution. | Desk: run both queries on the owner's site and compare counts |
| A27 | Whether the Issues section opens on "Filters" or "JQL" is not stored: it is derived from the stored query each time Settings opens (OD-S1). A hand-written query that matches one of the filter combinations character for character (after trimming and collapsing spaces) opens as filters. | A person who types such a query sees filters next time; the query and its results are unchanged. | Unit test of the parser; slice check |

## Blocking facts

None. The owner decided the query filters, the "Recently updated" preset, the "Next 7 days" window and storage (OD-Q1 to OD-Q3, OD-S1) on 2026-12-22.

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
**Arrival state (hypothesis):** At first launch, or after the compact window says the token or query was rejected, the developer opens Settings with their Jira site address and a token from their Atlassian or Jira profile at hand.
**Exit state:** so I can close Settings knowing JiraBar is syncing the right issues.
**Mode from job record:** hire (setup) would suggest `persuade`; overridden to `operate` because the performer already chose the client (`E6`) and the finish is a completed configuration, not a commitment.
**Break-stage P0 question:** the main job's break stage (Locate) is not on this surface. Its Confirm break (`E5`, trusting the data) is: Q1 asks whether JiraBar is syncing.
````

### Structure (snapshot of `.considered/settings/STRUCTURE.md`, SHA-256 `04bbd4eb45b89bf86d6ab8e3774c163f152df6d967c3dd34d2fff39692b232bf`)

````text
# Structure

**Surface id:** `settings`
**Route:** `structure x operate x flow`
**Frame:** `.considered/settings/FRAME.md`
**Target:** specification-only (`.considered/settings/DESIGN.md`)
**Status:** ready
**Revision:** 4, 2026-12-22: query filters and presets inside E7, the read-only query line E10, actions A4 and A5 (owner decisions OD-Q1 to OD-Q3, OD-Q7, OD-S1 in `FRAME.md`)
**Contract placement:** sidecar (`CONTRACT.md`); a `/* */` wrapper goes at the top of the settings view file when built.

## Assigned hand

Second of two hands drawn in one `roll --mode operate` command, assignment fixed before drawing (first to `menu-bar-popover`, second to `settings`).

| Layer | Assigned id | Name | Law carried into the surface |
| --- | --- | --- | --- |
| Organizing axis | `exception-feed` | Exception Feed | Organized around deviations from a working connection: the status block lists what is wrong, ordered by what blocks sync first (site, then sign-in, then query). Section order stays stable (Apple: people rely on a stable settings interface); the exceptions point into it. |
| Depth strategy | `overview-and-drill` | Overview And Drill | The status block answers Q1 completely; each exception has one direct path into the field that fixes it ("Update token" focuses the token field). Query results drill out to Jira through "Preview in Jira". |
| Framing | `status-first` | Status First | The window opens on a direct judgment against the target (connected and syncing). No measurable state means unknown, never healthy: before the first check it says "Not checked yet", not "Connected". |
| Direction | `bbc-ceefax-level-one` | BBC Ceefax Level One | Skeleton only: a fixed status header that stays at the top, category straps (the four section headers), explicit receipt state ("Checking acme.atlassian.net…" then "Connected · 12:04"), and labels on every link. The clothes (black field, teletext palette, block type) are not carried: native settings conventions own ground, controls and colour (`MODE-09`). |

**Reproduction key and generation:** `cns-ghj4ft77/0`
**Roll method:** script
**Rejected reroll history:** none

## Zone map

| Zone | Heading in the user's words | Questions | Elements | Object | Order rationale |
| --- | --- | --- | --- | --- | --- |
| S | Is JiraBar syncing? | Q1, Q5 | E1, E2, E3 | Connection | Status first: the judgment, then its time, then the fixes |
| C | Your Jira site and sign-in | Q2, Q3, Q8 | E4, E5, E6 | Connection, Credential | Site before sign-in: the credential is checked against the site |
| Q | Which issues, and how often | Q4, Q6, Q7 | E7, E8, E9, E10 | Query, Schedule | Needs a working sign-in to check; the query choice leads, its exact text follows |

Zone headings are structure labels; rendered section headers are "Jira site", "Sign-in", "Issues", "Updates" (`HON-06`).

## Hierarchy table

| ID | Element | Answers question | Tier | Devices and points | Position or disclosure | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | Connection judgment: symbol plus one sentence ("Connected to acme.atlassian.net · 12 issues") | Q1 | P0 | position 2 + size 2 (`.headline`) + whitespace 1 = 5 | top of the window, outside the form sections, never scrolls | The only element that says the window can be closed |
| E2 | Last successful update ("Updated 2 min ago") | Q5 | P2 | 0 (caption, secondary) | under E1 | Same source as the compact window's sync rail |
| E3 | Fix links, one per exception, in blocking order | Q5 | P2 | weight 1 (link) | under E2, only when something fails | Each focuses the field that fixes it |
| E4 | Jira site: Cloud or Server picker; org name or Server URL | Q2 | P1 | enclosure 1 + weight 1 | section "Jira site" | Existing labels kept |
| E5 | Sign-in: email or username, token or password, auth type (Server), "Check connection", Keychain note | Q3 | P1 | enclosure 1 + weight 1 | section "Sign-in" | Check result in text, with time |
| E6 | Token help link | Q8 | P3 | 0 | footnote under the token field (Cloud) or the auth type (Server) | Existing copy |
| E7 | Which issues: "Find issues with" (Filters, JQL). Filters: "Assigned to: You", Status, Due, "Updated in the last 7 days", "Sort by", and a "Presets" pull-down. JQL: the query field (monospaced, 3 to 5 lines). Match result and "Preview in Jira" on both sides | Q4 | P1 | enclosure 1 + weight 1 | section "Issues"; opens on the side the stored query fits (A27) | Jira's own error message when rejected; defaults are "My open issues" (OD-Q1, OD-Q7) |
| E10 | The query the filters send, read-only ("Query sent to Jira") | Q4 | P3 | 0 (footnote, monospaced, secondary) | Filters side only, under the filters | Exact text that "Preview in Jira" opens |
| E8 | Issue limit ("Show up to 10 issues") | Q7 | P2 | enclosure 1 | section "Issues" | Whole number of 1 or more |
| E9 | Refresh interval ("Check every 5 minutes") | Q6 | P2 | enclosure 1 | section "Updates" | Existing values |

## Action table

| ID | Action | Scope | Tier | Treatment | Risk | Label | Disabled rule | Loading | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Check the site, credential and query | S1 | primary | prominent system button, Return when a sign-in field is focused | safe | Check connection | enabled whenever fields are non-empty; with an empty required field it stays enabled and the result names the empty field (`ACT-17`) | label becomes "Checking…" at the same width; E1 reads "Checking acme.atlassian.net…"; second press ignored | trailing, last row of "Sign-in" |
| A2 | Open the Atlassian API token page | S2 | tertiary | link | safe | Get API token | Cloud only; hidden for Server | none | footnote under the token field |
| A3 | Open the current query in Jira's issue search | S2 | tertiary | link | safe | Preview in Jira | enabled when the site is valid; otherwise the result line says the site is not set | none | trailing in the query result line |
| A4 | Set every filter from a preset | S2 | tertiary | borderless pull-down menu; a checkmark on the preset the filters match | safe (reversible: pick other filters) | Presets | Filters side only; always enabled there | none (writes at once) | trailing on the "Find issues with" row |
| A5 | Replace a custom JQL query with the default filters | S2 | overflow (reachable only through the "Filters" segment while the stored query is custom) | destructive-role button in an alert; "Cancel" is the default button | destructive: the custom query is overwritten and cannot be restored | Replace Query | shown only in the alert | none | alert sheet on the settings window, after choosing "Filters" |

## Layout and state plan

**Target viewport or medium:** one `NSWindow` titled "JiraBar Settings", titled and closable only (minimize and zoom dimmed, per Apple's settings guidance), not resizable, width 500 pt, height to content. Grouped `Form`.
**Reading order and P0 placement:** status block (E1 to E3) → Jira site → Sign-in → Issues → Updates. Tab order follows it.
**Default disclosure:** all sections open; Server-only and basic-auth fields appear only for their mode (existing behaviour). The Issues section shows one side at a time: Filters when the stored query is empty or one of the filter combinations, JQL otherwise (A27).
**Responsive priority behavior:** fixed-width window; at the largest text size the form grows taller, and the status block keeps its top position.
**Data regions and freshness budgets:** the status block reads the same snapshot state as the compact window; "Check connection" refreshes it.
**Required states:** full table in `DESIGN.md` §3.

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
| Assignee, project or priority filters | not used | the filters always mean your issues (A24); other queries use JQL |

## Canonical contract

Identical to `.considered/settings/CONTRACT.md`.

```text
CONSIDERED-CONTRACT v1
THESIS:     Settings opens with a plain judgment of whether JiraBar is syncing and what to fix, then the fields in dependency order; it refuses a bare form whose only feedback is an unlabeled icon.
DECISION:   The developer decides whether JiraBar is connected to the right site with an accepted credential and the right query, within a few minutes at setup or after a sync problem; being wrong costs an empty or wrong list or a token pasted where it should not go.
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
ZONES:
  S "Is JiraBar syncing?" :: Q1,Q5 :: E1,E2,E3
  C "Your Jira site and sign-in" :: Q2,Q3,Q8 :: E4,E5,E6
  Q "Which issues, and how often" :: Q4,Q6,Q7 :: E7,E8,E9,E10
HIERARCHY:
  P0 E1 - the connection judgment is the only thing that tells the developer they can close the window, and every field exists to change it
  P1 E4, E5, E7
  P2 E2, E3, E8, E9
  P3 E6, E10
  P4 chrome: window title, close button, section headers, field footnotes
ACTIONS:
  S1 primary "Check connection" safe
  S2 tertiary "Get API token" safe
  S2 tertiary "Preview in Jira" safe
  S2 tertiary "Presets" safe
  S2 overflow "Replace Query" destructive
DELETED:    centered form with spacers - the grouped form is the system settings layout; icon-only Test result - replaced by a text judgment with a time; Preferences window title - macOS names this window App Name Settings; an empty query as a setup problem - an empty query runs My open issues (OD-Q7)
ROLL:       exception-feed, overview-and-drill, status-first, bbc-ceefax-level-one, cns-ghj4ft77/0
```

## Principles Applied

- FORM-02 (no step is a dead end): closing the window is always available and loses nothing, because values save as typed; the status block says what still blocks sync.
- FORM-03 (inputs look like inputs): native bordered text and secure fields in a grouped form.
- ACT-17 (never disable silently): "Check connection" stays enabled; an empty field is named in the result instead of a dimmed button.
- ACT-20 (toggles are state, flows get setup affordances): the instance type is a picker that swaps the field set, not a toggle; connection is a check with a result.
- CONT-06 (controls carry their consequences): the interval reads "Check every 5 minutes"; the limit reads "Show up to 10 issues" with "“Needs you” checks only the issues shown." beneath it; "Next 7 days" carries "Includes overdue issues." (OD-Q3); the filters show the exact query they send (E10).
- ACT-08 and ACT-19 (destructive actions and confirmation content): replacing a custom query names the query and the effect ("replaces it with “My open issues”, and JiraBar can't bring it back"); "Cancel" is the default button.
- STATE-03 (errors are actionable): rejected token, unreachable site, invalid site and rejected query each name the cause and the field.
- COMP-19 (native controls wear the theme): system controls only; no custom field chrome.
- MODE-09 and MODE-10: native settings conventions own the window; the dealt direction lands as the fixed status header with explicit receipt state.
- HON-01: the Keychain note states only P14 facts.

## Structure exit

- [x] Every zone answers ranked questions and has 3 to 7 distinct elements.
- [x] Exactly one P0 and three to five P1 elements are declared.
- [x] P4 chrome is explicitly demoted.
- [x] Every action has scope, tier, risk, and state behavior.
- [x] Contract is valid in its wrapper or sidecar form.
````

### Canonical contract (`.considered/settings/CONTRACT.md`, SHA-256 `ed903b811bc7f4ad07fbec76f8ac0729aa1887ca7b184ceceaa162c6c678df03`)

````text
CONSIDERED-CONTRACT v1
THESIS:     Settings opens with a plain judgment of whether JiraBar is syncing and what to fix, then the fields in dependency order; it refuses a bare form whose only feedback is an unlabeled icon.
DECISION:   The developer decides whether JiraBar is connected to the right site with an accepted credential and the right query, within a few minutes at setup or after a sync problem; being wrong costs an empty or wrong list or a token pasted where it should not go.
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
ZONES:
  S "Is JiraBar syncing?" :: Q1,Q5 :: E1,E2,E3
  C "Your Jira site and sign-in" :: Q2,Q3,Q8 :: E4,E5,E6
  Q "Which issues, and how often" :: Q4,Q6,Q7 :: E7,E8,E9,E10
HIERARCHY:
  P0 E1 - the connection judgment is the only thing that tells the developer they can close the window, and every field exists to change it
  P1 E4, E5, E7
  P2 E2, E3, E8, E9
  P3 E6, E10
  P4 chrome: window title, close button, section headers, field footnotes
ACTIONS:
  S1 primary "Check connection" safe
  S2 tertiary "Get API token" safe
  S2 tertiary "Preview in Jira" safe
  S2 tertiary "Presets" safe
  S2 overflow "Replace Query" destructive
DELETED:    centered form with spacers - the grouped form is the system settings layout; icon-only Test result - replaced by a text judgment with a time; Preferences window title - macOS names this window App Name Settings; an empty query as a setup problem - an empty query runs My open issues (OD-Q7)
ROLL:       exception-feed, overview-and-drill, status-first, bbc-ceefax-level-one, cns-ghj4ft77/0
````

### Cross-surface facts (snapshot from `.considered/menu-bar-popover/FRAME.md`, SHA-256 `52c5d86d26c581ebd49f0a7789b3e3d2a16fa6c7ce22bc9b6de656ae424f6b5a`)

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

### Evidence and limitations

| Evidence | Location or observation | Limitation |
| --- | --- | --- |
| Render or screenshot | none | Specification only: visual, responsive, contrast and render accessibility gates are `blocked`. |
| Source target | Current implementation: `feature/modernize` at commit `fbe47af`. `JiraBar/Views/PreferencesView.swift` is the window this artifact supersedes; its query field is `TextField("JQL Query:", text: $jql, prompt: Text(DefaultQuery.myOpenIssues))`. `JiraBar/Core/DefaultQuery.swift` defines `myOpenIssues = "assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC"` and `effective(_:)` (the stored query, or `myOpenIssues` when it is empty or white space), used by the search, the "Open search results" route and the snapshot's query signature (commits `48bdedf`, `4ffc5be`, OD-Q7). The `jql` Defaults key is `Key<String>("jql", default: "")`. No source implements the query filters. | The artifact's filters, presets and states are unbuilt. |
| Contract lint | `node <skill-dir>/bin/considered.mjs contract .considered/settings/CONTRACT.md`, 2026-12-22, revision 4 (SHA-256 above): "No findings in contract-internal checks", 0 blocking, 0 major, 0 minor. The copies in `STRUCTURE.md` and in this packet are byte-identical to `CONTRACT.md`. | Contract-internal consistency only. |
| Source lint | `node <skill-dir>/bin/considered.mjs lint .considered/settings/DESIGN.md`: "No supported source files found". | Not applicable to a Markdown specification. |
| Jobs lint | Not rerun: `.considered/JOBS.md` is unchanged by revision 4. | Record is a hypothesis from owner interviews. |
| Accessibility or responsive check | none | Blocked: no render, no VoiceOver or keyboard run. |
| Jira JQL facts used by §2.3 | Atlassian's Jira Server advanced-searching references, read 2026-12-22: functions (`confluence.atlassian.com/jirasoftwareserver/advanced-searching-functions-reference-939938746.html`): `endOfDay()` / `endOfDay("inc")` "Perform searches based on the end of the current day", where `inc` is `(+/-)nn(y|M|w|d|h|m)` and "If the time unit qualifier is omitted, it defaults to the natural period of the function, e.g. endOfDay("+1") is the same as endOfDay("+1d")"; example "Find issues due by the end of tomorrow: `due < endOfDay("+1")`"; `startOfDay()` / `startOfDay("inc")` likewise. Fields (`…/advanced-searching-fields-reference-939938743.html`): `statusCategory` with values To Do, In Progress, Done (example `statusCategory = "To Do"`); `resolution = unresolved` for unresolved issues; `updated` accepts relative dates in weeks, days, hours and minutes (example `updated < "-2w"`); "the due date relates to the date only (not to the time)". The functions reference names no time zone. | Read from the Server documentation; the Cloud equivalents were not readable through the fetch tool on that date (page truncated). The filters' JQL has not been run against a live Cloud or Server site. |

### Component and library evidence

Not applicable: the artifact uses system SwiftUI and AppKit controls only (`Form`, `Picker`, `Toggle`, `Menu`, `TextField`, `NSWindow`, alerts); no component library is chosen.

## Steelman (`EVAL-16`)

The builder leaves this empty. The reviewer fills it after the structure pass: state the strongest structurally different alternative to the shipped hand, the case for it in its own best terms, and why the shipped structure still wins on this brief. If that case cannot be made, the alternative was never genuinely considered and the structure finding is at least S2.

```text
<strongest rejected alternative, its best case, and why the shipped structure survives it>
```

## Required reviewer output

Write `.considered/settings/REVIEW.json` from the considered skill's `assets/templates/REVIEW.json`. Each finding must include ID, severity, rule, description, evidence, exact fix, and effort. End with the gate, weighted score if scorable, ordered fix list, working elements, and scope limitations. Combine with the check evidence via `node <skill-dir>/bin/considered.mjs gate <report.json...> --review .considered/settings/REVIEW.json`.
