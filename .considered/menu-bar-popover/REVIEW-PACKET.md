# Considered review packet v1

Prepared by the build context on 2026-12-22 for revision 3 and frozen, except for the "Render evidence" section, which the builder fills with screenshot paths, the prototype commit and the validation result only, before the review starts. It contains evidence, not a defense of the design. Every snapshot below is copied from the workspace files named in each heading as of this date; the reviewer does not need those files, and must not request the builder's reasoning.

## Reviewer instructions

Review the artifact adversarially: find reasons it fails. Judge the artifact and evidence, not presumed intent. Do not request the builder's reasoning. Run the pass order and gate in the considered skill's `references/critique.md`, routing to `references/accessibility.md`, `references/states.md`, `references/actions.md` and `references/hierarchy.md` only as findings require. Run every pass on the whole artifact; do not limit the review to what changed. Fill the steelman section below. Name what works so later fixes do not regress it.

This is a rendered follow-up review of revision 3 of the artifact, to run once the phase 1 fixtures prototype (artifact §7.1) exists and its screenshots are attached in the "Render evidence" section below. Earlier reviews exist in the workspace (`REVIEW.r1.json`, `REVIEW.r2.json`, and the current `REVIEW.json`, all marked stale). They are not part of this packet: do not open any of them or use their findings. The artifact's §15 lists what changed between revisions; it is a change record, not evidence that anything works.

The job record is `record: hypothesis`: run `JOB-12` (every product behaviour the artifact states must trace to the Product context snapshot below, or to an owner decision `OD1` to `OD10` in the Frame snapshot, never to the job trace). Judge visual, responsive, contrast and render accessibility gates only from the attached screenshots and the attested `RENDER-EVIDENCE.json`. If the "Render evidence" section is still empty when you start, the review scope is specification-only: mark those gates `blocked`, never `pass`, and say so in `limitations`. Screenshots show fictional fixture data; judge the surface, not the sample values.

## Review identity

**Surface id:** `menu-bar-popover`
**Review pass:** follow-up (revision 3, rendered)
**Fresh context:** to be set by the reviewer (`true` only if the reviewer has not seen the build conversation)
**Review scope:** `render-and-source` when the screenshots below are attached (the source is the specification plus the phase 1 prototype); otherwise `specification-only`
**Artifact under review:** `.considered/menu-bar-popover/DESIGN.md` (the whole file: §1 contract fields, §2 layout, §3 state matrix and precedence, §4 copy, §5 accessibility, §6 architecture, §7 build plan and §7.1 phase 1 prototype brief, §8 open questions, §9 outcomes, §10 decisions, §11 supersession ledger, §12 to §14, §15 change record), plus the phase 1 screenshots listed below
**Preview or screenshot evidence:** pending: the "Render evidence" section lists the required captures; they are taken from the live desktop after the owner grants Screen Recording permission
**Contract placement:** sidecar (`.considered/menu-bar-popover/CONTRACT.md`); when the phase 1 source exists, the same block sits in a `/* */` comment at the top of the popover root view file

## Frozen inputs

### Product context (snapshot of `.considered/PRODUCT.md`)

```text
Product or service: JiraBar, a native macOS menu bar client for Jira Cloud and Jira Server/Data Center. It polls one JQL search on a timer and shows the matching issues from the menu bar.
Requested outcome: a UX redesign proposal (specification only) for the status item plus its compact surface (menu-bar-popover) and the settings window (settings). No app source changes in this pass.
Target platform and viewport: macOS 26.0 minimum. Menu bar agent app (LSUIElement=YES, no Dock icon). Compact surface anchored under a status item on any display, including notched laptop displays and secondary displays.
Source or delivery target: JiraBar/ (single Xcode target, Swift 5 language mode, strict concurrency complete). Delivery: specification-only.
Existing system to preserve: system fonts and semantic colours (secondaryLabelColor for secondary text), template Jira status icon (mark-gradient-white-jira), hash and project image assets, SF Symbols on footer actions, pure Core/ layer with hostless unit tests, closure-based Alamofire networking, Defaults keys in DefaultsExtensions.swift, Keychain-only secrets.

Current behaviour (source facts and documented Jira API facts; copy may state these):
P1  One JQL search per refresh. Fields id,assignee,summary,status,issuetype,project, expand=transitions, maxResults (default "10", stored as a string).
P2  Refresh runs on a repeating timer (default 5 min, clamped 1 to 1440 min) and fires once at launch and when Preferences closes.
P3  Status item shows the template Jira icon plus a count: the number of returned issues, N+ when more match than were returned.
P4  A failed refresh keeps the last good count and content. Only a first-ever failed load shows the empty 0 state. A result from an older refresh than the newest is dropped.
P5  Issues are grouped by status name, alphabetical. Row: summary (truncated at 50 chars, tooltip with full text), key, assignee or Unassigned, issue type.
P6  Selecting an issue opens <base>/browse/<KEY> in the default browser.
P7  Each issue offers the workflow transitions Jira returns for it; choosing one POSTs /rest/api/2/issue/<KEY>/transitions, then refreshes. Success posts a JiraBar notification.
P8  Footer: Refresh, Open Search results (<base>/issues?jql=), Create issue (/secure/CreateIssue!default.jspa, in browser), Preferences (⌘,), About JiraBar, Quit; New version available last when a newer GitHub release exists.
P9  Error notifications are deduplicated per message by NotificationGate; a manual Refresh always notifies on failure. Invalid configuration notifies "Invalid Jira configuration".
P10 Preferences: Cloud or Server picker; Cloud email, org name (https://<org>.atlassian.net), API token; Server URL, auth type (PAT or username and password), username, token; JQL; max results; refresh rate (1, 5, 10, 15, 30 min); Test button with valid or invalid icon.
P11 Credential check: Cloud GET /rest/api/3/myself; Server a one-result v2 search requiring a non-anonymous X-AUSERNAME.
P12 Nothing is cached across launches.
P13 Open Preferences or About brings the existing window to the front instead of creating another.
P14 Tokens and passwords are stored in the Keychain (jiraToken, jiraServerToken). Auth headers are attached only to URLs built by JiraEndpoints for the configured host; a Cloud org name is restricted to letters, digits and hyphens so it cannot redirect requests.
P15 Jira returns, per issue, the workflow transitions currently available to the requesting user; a transition POST can fail when Jira requires fields on a transition screen (HTTP 400).
P16 Jira answers a search with an unparseable JQL with HTTP 400 and human-readable errorMessages; a rejected credential returns HTTP 401 (403 for some Server setups). JiraBar does not decode either today; Alamofire's validation error is shown.
P17 Each transition Jira returns carries its target status as `to` (status name, id, statusCategory), in the search's expand=transitions payload as well as the transitions endpoint. A transition POST answers 204 on success. Cloud documents 400 (no transition given, no permission to transition, or a field not on the transition screen), 401 (credentials incorrect or missing), 404 (issue not found, or the user cannot view it) and 409 (conflicting update). Data Center 12.0 documents 400 (transition not valid, or no permission), 404 (issue does not exist) and 500 (incorrect transition id). JiraBar decodes only the transition name and id today. [Atlassian OpenAPI: Cloud v2/v3 IssueBean.transitions -> IssueTransition.to (StatusDetails), POST /rest/api/2/issue/{issueIdOrKey}/transitions; Data Center 12.0.0 IssueBean.transitions -> TransitionBean.to (StatusJsonBean)]
P18 On Cloud, GET /rest/api/3/myself returns the signed-in user, including accountId; issue assignee objects carry accountId. JiraBar calls /myself only as the Cloud credential probe today and decodes no accountId. [Cloud v3 User.accountId, UserDetails.accountId]
P19 Data Center documents the X-AUSERNAME response header as the username of the authenticated user, or 'anonymous'; user objects carry the username as name. JiraBar reads the header only in the Server credential check, which avoids /myself because it returns 401 on some Server instances with valid PATs (source comment). [Data Center 12.0.0 "Special request and response headers", UserBean.name]
P20 Data Center documents GET /rest/api/2/myself ("Get currently logged user"; "cannot be accessed anonymously"), returning a UserBean with the username as name. The Server credential check accepts a successful search that carries no X-AUSERNAME header, and the Server username is stored as jiraServerUsername (used for basic auth only). [Data Center REST v11002 GET /api/2/myself (getUser); validateCredentials; DefaultsExtensions.swift]

Brief-requested behaviour (owner quality brief, to be built; copy may state these once built):
R1 A freshness promise: source, maximum age before misleading, and how the UI shows it; source-update time kept distinct from last successful fetch.
R2 A full state inventory: preview, unconfigured, empty, loading, fresh, stale, offline with cache, unavailable without cache, auth required.
R3 Cached content renders first; the surface never blocks on the network.
R4 Explicit labels such as "Needs you" and "Last updated"; monospaced digits for counts and times.
R5 No false "all clear" when state cannot be verified.
R6 Keyboard-reachable primary action, no hover-only functions, discoverable Settings, Help and Quit without a Dock icon.
R7 Settings, history and long forms live in separate windows, not in the compact surface.
R8 Domain (StatusSnapshot, Priority, FreshnessPolicy, Route) and Presentation (Summary, DesignTokens, PreviewFixtures) separated from views; priority, freshness and routing unit-tested.

Owner brief, additional supplied guidance (verbatim distillation from the handoff): benchmark Flighty-level information priority (not visuals); ship one complete workflow plus one excellent compact surface plus credible missing, old and changing data behaviour; menu bar item answers "Do I need to look right now?" (compact symbol or value plus a meaningful accessibility label, not loud on normal updates); popover answers "What changed, what's my next action?" (summary first, actionable exceptions next, ordinary items after); widget only if it serves the job, likely defer; Live Activity likely not applicable; MenuBarExtra menu for short command lists, .menuBarExtraStyle(.window) for a composed status surface; check dismissal and focus, notched small Mac, multiple displays; one visual anchor per compact surface; system type and semantic styles; remove needless outlines, badges and nested cards; domain metaphor (Jira workflow stages); native controls, materials (Liquid Glass on macOS 26), SF Symbols; motion explains change, calm recurring updates, Reduce Motion alternative; colour always paired with text, shape or symbol; copy for the next decision; owner wants Apple's Liquid Glass design language, native first, custom only where it explains something.

Voice: calm, factual, plain English, sentence case; states the next decision.
Never sounds or looks like: an alarm, a notification centre, a dashboard of badges; a Jira web-app clone inside a popover.
Out of scope: issue editing beyond workflow transitions, comments, creating issues in-app (stays a browser link), multi-account, widgets, Live Activities, history views, a daily report.

Constraints:
Data: one JQL search per refresh; maxResults caps the set; no updated, priority, duedate, or statusCategory decoded today; JQL default is empty (unconfigured).
Data: Cloud uses REST v3 search/jql, Server REST v2 search; transitions always v2.
Platform: macOS 26.0 minimum; accessory app; sandbox with network.client only. AppDelegate is the coordinator for the status item, timer and refresh.
Performance: refresh is a single request; transitions come via expand, not per-issue calls.
Brand: template Jira mark in the menu bar; system appearance elsewhere.
Compliance or accessibility: secrets in Keychain only; VoiceOver labels exist on rows, symbols and preference controls.
Delivery: closure-based Alamofire; no new Defaults keys without need; keep existing key names.

Assumptions: A1 the JQL returns issues assigned to the performer (every row still shows its assignee or "Unassigned"); since the owner decision of 2026-12-22 menu-bar-popover checks the assignee itself (P18, P19), so A1 affects only which issues are listed. A2 duedate, priority, updated and status.statusCategory are present on both Cloud and Server search responses when requested.
Blocking facts: none.
```

### Frame (snapshot of `.considered/menu-bar-popover/FRAME.md`)

```text
Route: frame x operate x existing. Delivery: specification. Status: ready. Revised 2026-12-22 (revision 3).
The surface is the status item plus the compact window it opens. It replaces the NSMenu built in AppDelegate.makeMenuItems.

Brief score: PS1 1, PS2 2, PS3 2, PS4 1, PS5 1, PS6 2, PS7 2, PS8 1. Total 12/16. Gate: proceed.

Decision: The developer decides which open issue to pick up next, or that nothing needs them yet, within a glance of a few seconds, using the issues their query returns with Jira's status, due date, priority and last-change time; being wrong costs a focus-breaking trip to Jira in the browser, or starting the wrong work while a due issue waits.
Human goal: complete.
Observable finish: the developer opens the chosen issue in Jira, or moves it to its next status, or closes the window knowing nothing needs them, without opening Jira's issue search.

Mode: operate. Surface route: existing. Dashboard type: operational (compact variant).
Mode collision: start-of-day review by status is the same operate task over the same list, served by the stage groups below the exceptions. Settings, history and About are separate windows.
Container: a popover-style window; a compact NSMenu on secondary click for the short command list (Refresh, Settings, Help, About, Quit, update).

Question inventory:
Q1 P0 Which issue needs me first? | pick it up now, or keep scanning | every open | default | O1, O2
Q2 P1 Do I need to look right now? | open the window or stay in the current task | every glance | default (status item) | O1, O5
Q3 P1 Is this current enough to trust? | act on the list, or refresh or fix sign-in first | every open | default | O3
Q4 P1 What else is on my plate, by stage? | choose among ordinary work | most opens | default | O2
Q5 P1 Where is the issue someone just mentioned? | open it by key or title words | after a ping | default | O4
Q6 P2 Why does it need me? | trust the ranking, or override it | every exception | default | O1
Q7 P2 Can I move it on from here? | change status without opening Jira | after finishing work | default (one control) | O6
Q8 P2 What changed since I last looked? | re-read a changed issue before picking | some opens | default, passive marker | O7
Q9 P3 Am I seeing everything my query matches? | widen the query or open the rest in Jira | when capped | conditional | O3

Object model:
Issue | identity: summary, with key as the spoken handle | attributes: needs-you reasons; assigned to the signed-in user or not; status and its stage; due date; priority; last changed in Jira (updated); key; type; project; assignee or "Unassigned" | states: to do, in progress, done, unknown; local: new to the list, changed since last look, moving, moved, move failed | in one project; offers zero or more transitions | open in Jira; move to a status
Snapshot | the configured site plus the query, for one signed-in account | last successful fetch time; capped flag and total; issue count; signed-in identity (known, checking, or not confirmed) | unconfigured, first load, fresh, refreshing, failed within budget, stale, offline with cache, unavailable without cache, sign-in rejected, query rejected, identity checking, account not confirmed | holds issues | refresh now; open settings
Transition | name | id; target status (to, P17) | available, pending, succeeded (still listed, left the list, refresh failed), failed (needs fields, sign-in rejected, conflicting change, not accepted, not found, offline, lost contact) | belongs to an issue | move
Find text | typed text | key-shaped or words | empty, matches, exact key, no match, key not in list | filters the issue list and sets the selection | open the key in Jira; clear

Where the evidence disagrees:
Changes split (missing changes named as a struggle and a done criterion; the owner dropped "notice changes quietly"): pull, never push. A row that entered the list, or whose Jira change time is later than the moment the window last closed, carries a passive marker ("New", "Changed"). Markers never post a notification, never change the status item, never make an issue "need you", and clear when the window closes. Resolved 2026-12-22: the owner chose to ship the markers this way.
Transitions split (status change is tedious; not a done criterion): Move stays one control in the selected-issue detail and one entry in each row's context menu; never primary.
Notifications split (notifications are the alternative that would win; noise is a worry): no new notification types; in-place feedback for a background refresh or a move while the window is open; existing notification only when the window is closed by then. Background offline failures never notify (OD8); a user-clicked Refresh that fails always notifies (OD8, owner commit 708b3ef).

Owner decisions carried as constraints: never blank (old content until new is ready); update notice stays last; restored "project" and "hash" icons; no repeated notifications; failed refresh keeps last good count and content; "Unassigned"; no Dock icon; adaptive grey secondary text; reuse open windows; VoiceOver labels; ⌘, for Settings; "N+" capped count. Superseded by OD3: row click opens the browser (current behaviour). Superseded by OD1: total count in the status item (current behaviour).

Owner decisions, 2026-12-22 (owner decision interviews, elicited (owner); supplied product decisions):
OD1 The status item shows the needs-you count only, and the icon alone when nothing needs you. (The variants for counts that cannot be trusted are settled by OD6 and OD7.)
OD2 "Needs you" = assigned to me AND not done AND (overdue OR due within the next 2 days OR priority High or Highest, or equivalent). Only issues assigned to the signed-in user count.
OD3 A row click selects the issue and shows its detail. Return, double-click or "Open in Jira" opens it in the browser.
OD4 "New" and "Changed" markers are passive, in the window only: no notifications and no status-item change.
OD5 The on-disk snapshot cache is approved: no credentials, inside the sandbox container, cleared on sign-out or account change.
OD6 The status item uses the honest variants. The plain mark appears only when it is verified that nothing needs you. It dims while loading with no cache or when the data is stale, shows "0+" when the set is capped and none of the fetched issues qualifies, and shows "!" when the owner must act.
OD7 Identity unknown: the status item is dimmed while JiraBar retries automatically. If it keeps failing, it changes to "!" and the window offers a sign-in remedy.
OD8 Background offline failures are silent: no notification; the dimmed status item and the window's freshness line carry them. A user-clicked Refresh still always notifies. JiraBar recovers automatically when the network returns.
OD9 "Due within the next 2 days" means today, tomorrow and the day after, plus overdue.
OD10 "JiraBar Help" opens https://github.com/mamjed-cms/JiraBar#readme.

Assumptions:
A1 (product) the query returns the performer's own issues; since OD2 it affects only which issues are listed.
A2 (product) duedate, priority, updated and status.statusCategory are returned on Cloud and Server when requested.
A5 an issue needs you when it is assigned to the signed-in user (A17), its stage is not done, and Jira says it is overdue, due within the next 2 days (A18), or at a top priority; "High or Highest, or equivalent" is read as "Highest" and "High" plus "Blocker" and "Critical", case-insensitive. The other default names ("Medium", "Low", "Lowest", "Major", "Minor", "Trivial") are recognised as not top. Any other name is unranked: an unranked issue of yours never enters "Needs you", but it makes the count a lower bound ("N+" or "0+") and the all-clear names it.
A6 freshness budget: stale once the last successful fetch is older than twice the refresh interval, never sooner than 10 minutes; never rendered as copy.
A7 window width 380 pt; height grows to the smaller of 620 pt or visible screen height minus 80 pt, then scrolls.
A8 find filters the cached list only, by key prefix or summary words, and offers "Open KEY in Jira" for key-shaped text; no server text search.
A9 (owner-approved, OD5) the last good snapshot (issues, fetch time, capped flag, seen baseline, and a SHA-256 digest of the signed-in identity, never the plain identifier) is cached as a file in the app's sandbox container, never containing credentials, discarded when the site or query changes, when the account changes, and on sign-out.
A10 primary click toggles the window; secondary click or Control-click opens the compact command menu.
A11 on open, the first issue in "Needs you" is selected; with none, nothing is selected and the detail area shows the all-clear statement. This default applies only on open and after find is cleared; when a selected issue leaves the list, selection moves to a neighbouring row and falls to none only when no rows remain.
A12 default maxResults stays at the owner's stored value; ranking runs only on fetched issues and says so when capped.
A17 (OD7) "assigned to you" is decided without an extra request per refresh once the identity is known. Cloud: assignee.accountId equals accountId from GET /rest/api/3/myself (P18), fetched at launch before the first search and on a site or credential change. Server/Data Center: assignee.name equals the X-AUSERNAME header of the same search response (P19), case-insensitive; when the header is absent, the configured username (jiraServerUsername, P20, A23) is used, and with no configured username GET /rest/api/2/myself (P20) is tried. The identity's digest is cached (A9). While unknown, the probe re-runs before each refresh; after 3 consecutive refreshes whose search succeeded but whose probe failed, or at once when the Server answers /myself with 401 and gives no header, the account counts as not confirmed. Assumed to hold on older Server releases.
A18 (owner-confirmed, OD9) "due within the next 2 days" means a due date on or before today + 2 local calendar days: today, tomorrow and the day after, plus overdue.
A19 activation can be handed back on close: record NSWorkspace.shared.frontmostApplication before NSApp.activate(), then call activate(from:options:) on that app (documented as a request the system may refuse), falling back to NSApp.hide(_:); whether macOS honours the request every time is not documented.
A20 a menu opened from a key press with NSMenu.popUp(positioning: nil, at:in:) has no item highlighted until ↓ or ↑; Apple documents positioning, not highlighting.
A21 opening JiraBar from Spotlight (⌘Space, "JiraBar", Return) or with open -a while it runs delivers the reopen event to applicationShouldHandleReopen(_:hasVisibleWindows:); Apple documents the event for a Finder double-click and the Dock only; JiraBar has no Dock icon.
A22 NWPathMonitor reports a satisfied path when the network returns after sleep or loss, and an unsatisfied path while there is none; a request sent right after the path returns can still fail (DNS not ready, captive portal).
A23 on Server, when the response carries no X-AUSERNAME, the configured username (jiraServerUsername) equals the assignee's name (case-insensitive).
Blocking facts: none. Open owner questions (capped-set guidance, unranked priority names, dimming while offline inside the budget) are nonblocking, each with a recommended answer.
```

### Job trace (verbatim from `FRAME.md`)

```text
Record: hypothesis
Performer: J1 (developer, the owner; sole performer)
Job stage: Locate (break stage), Confirm (second break), Execute; Conclude for the related job J1-R2
Outcomes served:
  O1 Minimize the time to identify which open issue needs attention now after a focus block. Measure: time from compact surface open to the first issue opened (local signpost).
  O2 Minimize the likelihood of opening the browser to decide what to work on next. Measure: count of "open search in browser" per compact surface open; owner self-report of browser checks.
  O3 Minimize the likelihood of acting on out-of-date issue data without knowing its age. Measure: renders of cached data without a visible age (acceptance test, target zero).
  O4 Minimize the time to open a mentioned issue by its key or title words. Measure: time from compact surface open to issue opened via find (local signpost).
  O5 Minimize the count of interruptions caused by routine refreshes. Measure: notifications posted per day on background refresh; status item changes per day.
  O6 Minimize the number of steps to change an issue's workflow status. Measure: clicks or key presses from compact surface open to transition success.
  O7 Minimize the likelihood that a new or changed issue goes unnoticed until someone pings, through passive in-window markers only (split resolved by the owner, 2026-12-22). Measure: issues first seen in the compact surface before a ping (owner self-report).
jobs-score: 6/12
Anti-needs:
  X1 Noise on routine updates: repeated notifications, or a menu bar item that draws attention when nothing needs the performer.
  X2 Data shown as current when it is not; a count that cannot be trusted.
  X3 Credentials stored, shown, or sent anywhere except the Keychain and the configured Jira host.
Arrival state (hypothesis): When a task or focus block ends, a ping arrives, or the day starts, the developer is at their Mac with the menu bar visible, another app frontmost, and the status item in view.
Exit state: so I can pick up the right work without opening Jira to decide.
Mode from job record: use moment, so operate.
Break-stage P0 question: Locate breaks today (what needs attention now is indistinguishable from what is merely open). It drives Q1. Confirm holds a P1 (Q3) on the same view.
```

### Structure (snapshot of `.considered/menu-bar-popover/STRUCTURE.md`)

```text
Revised 2026-12-22 (revision 3); assigned hand, zones, tiers and contract unchanged.

Assigned hand (roll --mode operate, method: script; first of two hands drawn in one command, assignment fixed before drawing):
  Organizing axis  object-dossier       Object Dossier: organized around one named issue at a time: identity, state, why it needs you, available decisions, as a complete case.
  Depth strategy   master-detail-split  Master Detail Split: list and selected issue's detail visible together; choosing a row changes only the detail; list order, scroll and find text stay put.
  Framing          exception-first      Exception First: opens on what needs you (overdue, due, top priority, or a sync problem) before ordinary work; with no exception, a scoped, timed all-clear.
  Direction        bloomberg-terminal-1990s  Skeleton only: keyboard-addressable functions (type a key, press Return), synchronized panes, one-line density with tabular numerals, persistent status rail and command rail, change-local animation. Palette and type not carried: the owner brief pins native macOS 26 appearance.
  Key: cns-94nz884v/0. Rerolls: none.

Zone map:
  A "What needs me now"       Q1, Q2, Q3, Q6, Q7 | E1, E2, E3, E6, E7 | Issue (selected), Snapshot
  B "Everything on my plate"  Q4, Q5, Q8, Q9     | E4, E5, E8, E9     | Issue (collection), Find text
  Zone headings are structure labels and never render. Rendered section headers: "Needs you", Jira's status names.

Hierarchy:
  E1 P0 Selected-issue detail: reason line, summary (up to 3 lines), stage and status, due, priority, last changed in Jira, key and metadata, "Open in Jira". Position 2 + size 2 + whitespace 1. Top of the window under the sync line, at a fixed height whatever it holds; default selection is the first "Needs you" row; with none, holds a statement (all-clear variants, empty, unconfigured, unavailable, identity checking, account not confirmed, find no match, still loading, unlisted key).
  E2 P1 Status item value: Jira mark plus the needs-you count, or the mark alone only when it is verified that nothing needs you (OD1, OD6); dimmed, "0+" or "!" otherwise (OD6, OD7). Always visible in the menu bar. Never animates on routine refresh.
  E3 P1 Sync status line: age of last successful fetch, refresh in progress, or the sync problem and its fix. Top rail. Quiet when fresh.
  E4 P1 Issue list: "Needs you" section first, then stage groups with counts. Below the find field, scrolls. One issue appears once; one-line rows.
  E5 P1 Find field. First element of zone B, above the list it filters; holds keyboard focus on open.
  E6 P2 Reason labels ("Overdue by 2 days", "Due today", "Due tomorrow", "Due in 2 days", "Highest priority"; short forms on rows). First line of E1; trailing on any row with a reason.
  E7 P2 Move control ("Move to…" menu of Jira's transitions). In E1 beside the status; also in each row's context menu.
  E8 P2 New or changed marker. Symbol on list rows, text in E1's reason line. Passive (OD4); never notifies, never changes E2.
  E9 P3 Capped-list notice. Last row of the list, only when capped.
  C1 P4 Refresh button (sync rail). C2 P4 Settings button (command rail). C3 P4 More menu (Open search results, Create issue, JiraBar Help, About JiraBar, Quit JiraBar, update notice last when present), ⇧⌘M, an AppKit menu. C4 P4 Update notice, last row, conditional. C5 P4 Secondary-click command menu on the status item (Refresh, Settings…, JiraBar Help, About JiraBar, Quit JiraBar, update notice last).

Actions:
  A1  S1 primary   Open in Jira         safe        prominent button, Return, double-click; bottom trailing of E1; absent with no selection, when a statement holds E1 and Return activates the statement's default (prominent) button if it has one
  A2  S1 tertiary  Refresh now          safe        borderless icon, ⌘R; in-place progress; repeats ignored
  A3  S1 tertiary  Open Settings        safe        borderless icon, ⌘,; the same action is every state's Settings fix button, labelled "Open Settings", which focuses the field the state names
  A4  S1 overflow  Open search results  safe        More menu
  A5  S1 overflow  Create issue         safe        More menu
  A6  S1 overflow  About JiraBar        safe        More menu
  A7  S1 overflow  Quit JiraBar         reversible  More menu, ⌘Q
  A8  S3 secondary Move to status       reversible (Jira-dependent)  bordered button opening an AppKit menu of Jira's transitions (click, or → from the list or an empty find field); from the keyboard ↓ highlights a transition and Return commits, nothing highlighted until then; absent with no transitions; pending "Moving to In Review…" (the transition's target status)
  A9  S4 overflow  Open in Jira         safe        row context menu
  A10 S4 overflow  Move to status       reversible (Jira-dependent)  row context submenu; choosing a transition first selects that row, so pending and outcome show in E1 as for A8
  A11 S1 overflow  JiraBar Help         safe        menu item, ⌘?; More menu and secondary-click menu, before About; opens the README the owner chose (OD10)
  Moves are pessimistic: no optimistic success, no in-app undo, no copy claiming either. A keyboard user must highlight a transition with ↓ before Return commits.

Layout and state plan:
  NSPopover anchored to the status item, 380 pt wide, when opened by a click on the status item; when opened by a reopen (Finder or Spotlight), the same content in a panel at the top trailing corner of the active screen. Height computed when it opens (content up to min(620 pt, visible screen height − 80 pt)) and then fixed while open; the list scrolls inside it; detail and sync rail never scroll away; the detail has a fixed height, so selecting, filtering, refreshing or moving never shifts the list or the command rail.
  Reading order: sync rail → selected-issue detail → find field → list (Needs you, stage groups, capped notice) → command rail → update notice. VoiceOver follows the same order. Keyboard focus starts in the find field and Tab follows this order from there, wrapping.
  Default disclosure: every zone default; E9 and C4 conditional; Move one menu deep.
  Responsive: on short displays the list shrinks first; the detail keeps its fixed height (3 summary lines, full text in the accessibility label and in Jira); at the largest text sizes the reserved detail height is computed from the text size on open and the metadata line drops to a second row; tiers never reorder.
  Data regions: one snapshot, one source; budget per A6, never rendered.
  States summary: cached content first; first load without cache shows three skeleton rows and keeps the find field usable for issue keys; a failure inside the freshness budget is named quietly in the sync rail, and only past the budget does it escalate and dim the status item; rejected sign-in, rejected query and an account JiraBar cannot confirm escalate at once, one condition at a time in a fixed precedence; unavailable-without-cache replaces the list with the cause and one fix; an unknown signed-in identity lists issues by stage with no "Needs you" while JiraBar retries, then offers a sign-in remedy; capped shows E9 and qualifies the "Needs you" header; no transitions hides A8; each class of move failure names its remedy; a moved issue that leaves the list is confirmed in the sync rail; selection never falls to none while rows remain.

Deleted or deferred:
  alphabetical status grouping (deleted); 50-character summary cut with hover-only tooltip (deleted; E1 shows up to three lines with the full text in its accessibility label); "Transition to..." header item (deleted); transition success notification while the window is open (deleted; still posted if closed); top-level "Open Search results" (moved to overflow); issue description, comments, attachments (deleted); copy key or link (deleted); change notifications (deferred); widget, Live Activity (deferred); detached popover panel (deferred).

Principles applied (as recorded in STRUCTURE.md):
  IA-17 default render answers Q1 to Q5 with no click beyond opening; Move is the only one-level disclosure.
  IA-08 zone A is the three-second read; slower content lives in zone B.
  IA-21 find field is attached to the list it filters, not above the detail.
  IA-20 selecting a row changes the detail in place; "Open in Jira" is the only context change.
  COMP-14 Move is a native menu, never a second popover; Settings and About open as windows.
  IA-04 rows lead with the summary; the key follows in monospaced digits.
  IA-05 every row carries its stage symbol; stage-group rows sit under their status-name header, and the detail shows the stage symbol plus the status name; rows in "Needs you" carry the status name only in their accessibility label (a recorded width trade-off).
  HIER-13 E1 summary .title3 semibold against rows .body regular, plus whitespace isolation.
  HIER-04c reason labels use symbol plus text only.
  MODE-08 rails and headers monochrome; accent only on "Open in Jira" and selection.
  MODE-09, MODE-10 native ground and controls; the dealt direction lands as the keyboard function model and one-line tabular density.
  DASH-08 the status item does not animate or change shape on a routine refresh.
  ACT-12, ACT-13 "Open in Jira" bottom trailing in the detail; Move lists Jira's transitions in Jira's order.
  ACT-18 moves wait for Jira; outcome only after the response.
  HON-04 success reads "Moved to In Review" from the status Jira reports after refresh; a moved issue that leaves the list reads "Moved ABC-123. It's no longer in your list."
  STATE-03 every failure line names the cause and one fix ("Jira didn't accept your email and API token." with "Open Settings").
  A11Y-07, A11Y-08 every action has a key path with macOS Keyboard navigation on and off; Tab follows the visual order; activation returns to the previous app when the window closes; refresh results, failures and move results are announced.
  DASH-18 no hover-only information.
```

### Canonical contract (`.considered/menu-bar-popover/CONTRACT.md`)

```text
CONSIDERED-CONTRACT v1
THESIS:     The window opens on the one issue that needs you as a complete case beside the list it came from; it refuses the flat alphabetical menu where urgent and ordinary issues look the same.
DECISION:   The developer decides which open issue to pick up next, or that nothing needs them, within a few seconds of a glance; being wrong costs a focus-breaking trip to Jira or starting the wrong work while a due issue waits.
MODE:       operate
QUESTIONS:
  Q1 [P0] Which issue needs me first? -> A
  Q2 [P1] Do I need to look right now? -> A
  Q3 [P1] Is this current enough to trust? -> A
  Q4 [P1] What else is on my plate, by stage? -> B
  Q5 [P1] Where is the issue someone just mentioned? -> B
  Q6 [P2] Why does it need me? -> A
  Q7 [P2] Can I move it on from here? -> A
  Q8 [P2] What changed since I last looked? -> B
  Q9 [P3] Am I seeing everything my query matches? -> B
ZONES:
  A "What needs me now" :: Q1,Q2,Q3,Q6,Q7 :: E1,E2,E3,E6,E7
  B "Everything on my plate" :: Q4,Q5,Q8,Q9 :: E4,E5,E8,E9
HIERARCHY:
  P0 E1 - the selected-issue detail answers which issue first and why, and carries the open action, so the status item, list and find field all lead to it
  P1 E2, E3, E4, E5
  P2 E6, E7, E8
  P3 E9
  P4 chrome: refresh button, settings button, more menu, update notice, secondary-click menu
ACTIONS:
  S1 primary "Open in Jira" safe
  S1 tertiary "Refresh now" safe
  S1 tertiary "Open Settings" safe
  S1 overflow "Open search results" safe
  S1 overflow "Create issue" safe
  S1 overflow "JiraBar Help" safe
  S1 overflow "About JiraBar" safe
  S1 overflow "Quit JiraBar" reversible
  S3 secondary "Move to status" reversible
  S4 overflow "Open in Jira" safe
  S4 overflow "Move to status" reversible
DELETED:    alphabetical status grouping - workflow stage order is the domain order; summary cut at 50 characters with a hover-only tooltip - hover-only information is banned, and the detail shows up to three lines with the full text in its accessibility label; Transition to header item - the Move control names its purpose; transition success notification while the window is open - the result shows in place; top-level Open Search results - it is the failure path of the job and moves to overflow; issue description and comments - each would need a request per issue; copy key or link - no evidence supports it
ROLL:       object-dossier, master-detail-split, exception-first, bloomberg-terminal-1990s, cns-94nz884v/0
```

### Evidence and limitations

| Evidence | Location or observation | Limitation |
| --- | --- | --- |
| Render or screenshot | pending: see "Render evidence" below | Until the section below is filled, visual, responsive, contrast and render accessibility gates are `blocked`. |
| Source target | No source changed by revision 3 of the specification. The current implementation described in the Product context is `feature/modernize` at commit `708b3ef`. The phase 1 fixtures prototype (artifact §7.1) will add source; its commit is recorded in "Render evidence" when the screenshots are attached. | Fixture screenshots show the prototype, not the real-data slice (phase 2). |
| Contract lint | `node <skill-dir>/bin/considered.mjs contract .considered/menu-bar-popover/CONTRACT.md`, 2026-12-22, on revision 3 (contract text unchanged since revision 2, SHA-256 `f6fc7c56c01401fb38603967cd058d110dc3c4554e9536df1f71146e1448252d`): "No findings in contract-internal checks", 0 blocking, 0 major, 0 minor. The copies in `STRUCTURE.md` and in this packet are byte-identical to `CONTRACT.md`. | Contract-internal consistency only. |
| Source lint | `node <skill-dir>/bin/considered.mjs lint .considered/menu-bar-popover/DESIGN.md`: "No supported source files found". | Not applicable to a Markdown specification. |
| Jobs lint | `node <skill-dir>/bin/considered.mjs jobs lint .considered/JOBS.md --fix-total`, 2026-12-22: 0 leads; jobs-score 6/12. Not rerun for revision 3: `JOBS.md` is unchanged. | Record is a hypothesis from owner interviews (all rows `elicited (owner)`). |
| Accessibility or responsive check | none | Blocked: no render, no VoiceOver or keyboard run. |
| Platform API names | Checked against developer.apple.com documentation JSON on 2026-12-22 (tables below). | SF Symbol names were not checkable this way. |
| Jira API facts (P17 to P20) | Atlassian's published OpenAPI specifications, read 2026-12-22: Jira Cloud platform REST v2 and v3 (`swagger.v3.json`, `swagger-v3.v3.json`), Jira Software Data Center REST 12.0.0; P20 from the Data Center REST v11002 reference on developer.atlassian.com (`GET /api/2/myself`, `getUser`). | Older Server releases are not documented there; the artifact labels them an assumption (A17). A 403 answering a transition POST is documented for neither Cloud nor Data Center. |

Platform API facts (frozen; availability as documented, macOS):

| API | macOS | Documented abstract (shortened) |
| --- | --- | --- |
| `MenuBarExtra` | 13.0 | A scene that renders itself as a persistent control in the system menu bar. Documented initializers: `init(_:content:)`, `init(content:label:)`, `init(_:isInserted:content:)`, `init(isInserted:content:label:)`, and image variants. |
| `menuBarExtraStyle(_:)`, `.window` | 13.0 | A menu bar extra style that renders its contents in a popover-like window. |
| `NSPopover` | 10.7 | Topics include `contentViewController`, `behavior`, `show(relativeTo:of:preferredEdge:)`, `animates`, `contentSize`, `isShown`, `isDetached`, `performClose(_:)`, `close()`, `hasFullSizeContent` (14.0). |
| `NSPopover.Behavior.transient` | — | The system closes the popover when the user interacts with a UI element outside it. |
| `NSPopoverDelegate.popoverDidClose(_:)` | 10.10 | Invoked when the popover did close. |
| `NSStatusBarButton.appearsDisabled` | 10.10 | Whether the status bar icon has a disabled/off appearance while still being functional. |
| `NSFont.monospacedDigitSystemFont(ofSize:weight:)` | 10.11 | System font with monospaced digit glyphs. |
| `NSHostingController.sizingOptions`, `.preferredContentSize` | 13.0 | Hosting controller updates constraints for its content's ideal size. |
| `NSApplication.activate()` | 14.0 | Activates the receiver app, if appropriate. |
| `NSWorkspace.frontmostApplication` | 10.7 | Returns the frontmost app, which is the app that receives key events. |
| `NSRunningApplication.activate(from:options:)` | 14.0 | Attempts to activate the application using the specified options. Calling it doesn't guarantee activation; returns true if the request is allowed by the system. |
| `NSApplication.hide(_:)` | — | Hides all the receiver's windows, and the next app in line is activated. |
| `NSApplication.isFullKeyboardAccessEnabled` | 10.6 | Whether Full Keyboard Access is enabled in the Keyboard preference pane. |
| `NSMenu.popUp(positioning:at:in:)` | 10.6 | Pops up the menu at the specified location. If the positioning item is nil, the top left of the menu content frame is at the location. Returns true if tracking ended because an item was selected, false if tracking was cancelled. |
| `NSWorkspace.didWakeNotification` | — | Posted when the device wakes from sleep. |
| `NSCalendarDayChanged`, `NSSystemClockDidChange`, `NSSystemTimeZoneDidChange` | 10.9, 10.6, 10.5 | Posted when the calendar day of the system changes; when the system clock is changed; when the time zone changes. |
| `glassEffect(_:in:)`, `Glass`, `GlassEffectContainer`, `.glass` and `.glassProminent` button styles, `NSGlassEffectView` | 26.0 | Liquid Glass APIs. |
| `safeAreaBar(edge:alignment:spacing:content:)`, `scrollEdgeEffectStyle(_:for:)`, `backgroundExtensionEffect()` | 26.0 | Custom bar beside a view; scroll edge effect style; background extension effect. |
| `Settings`, `SettingsLink`, `openSettings` | 11.0, 14.0, 14.0 | Settings scene and presenters (require the SwiftUI App lifecycle). |
| `onKeyPress(_:action:)`, `onMoveCommand(perform:)`, `onExitCommand(perform:)`, `FocusState`, `defaultFocus(_:_:priority:)` | 14.0, 10.15, 10.15, 12.0, 13.0 | Keyboard handling and focus. |
| `accessibilityActions(_:)`, `accessibilityRotor(_:entries:)`, `accessibilityHeading(_:)`, `AccessibilityNotification.Announcement` | 13.0, 13.0, 12.0, 14.0 | Accessibility actions, rotors, headings, announcements. |
| `accessibilityReduceMotion`, `accessibilityReduceTransparency`, `accessibilityDifferentiateWithoutColor`, `colorSchemeContrast` | 10.15 | Environment values for system accessibility settings. |
| `contentTransition(_:)`, `.numericText(countsDown:)`, `TimelineView`, `Date.RelativeFormatStyle` | 13.0, 13.0, 12.0, 12.0 | Numeric text transitions; scheduled updates; relative dates. |
| `Observable()` macro | 14.0 | Observation. |
| `NSStatusItem.isVisible` | 10.12 | Whether the menu bar currently displays the status item. "This property returns true even if the status item is temporarily hidden due to insufficient space in the menu bar." |
| `NSApplicationDelegate.applicationShouldHandleReopen(_:hasVisibleWindows:)` | — | Whether the app responds to reopen AppleEvents. "These events are sent whenever the Finder reactivates an already running application because someone double-clicked it again or used the dock to activate it." Returning false makes NSApplication do nothing further. |
| `NSPopover.show(relativeTo:of:preferredEdge:)` | 10.7 | "If the positioning view is not visible, this method does nothing." |
| `NSPopover.isShown` | 10.7 | "The popover is considered to be shown from the point when show(relativeTo:of:preferredEdge:) is invoked." |
| `NSScreen.main`, `NSScreen.visibleFrame` | — | The screen containing the window with the keyboard focus; the visible frame excludes the Dock, the menu bar and, on Macs with a camera housing, the bezel area. |
| `NSPanel.isFloatingPanel`, `NSWindow.hidesOnDeactivate` | — | Panels do not float by default; floating suits panels oriented to the mouse. `hidesOnDeactivate` defaults to false for NSWindow and true for NSPanel. |
| `NSWindowDelegate.windowDidResignKey(_:)` | 10.10 | Tells the delegate that the window has resigned key window status. |
| `NSVisualEffectView.Material.popover` | 10.11 | The material for the background of popover windows. |
| `NWPathMonitor`, `pathUpdateHandler`, `start(queue:)`, `NWPath.Status.satisfied` | 10.14 | An observer to monitor and react to network changes; satisfied: "The path is available to establish connections and send data." |
| `ProcessInfo.arguments` | 10.0 | The command-line arguments for the process, including the executable name first. |

Not documented on the pages above, and so not frozen as facts: any API that reports a status item hidden by the notch or a crowded menu bar; whether Spotlight or `open -a` delivers the reopen event to a running app; whether a menu opened from a key press highlights an item; whether macOS grants every activation request; whether a satisfied `NWPath` means DNS and the Jira host are reachable.

Apple guidance consulted (frozen quotes from developer.apple.com, 2026-12-22):
- Adopting Liquid Glass: "In system frameworks, standard components like bars, sheets, popovers, and controls automatically adopt this material." "Avoid overusing Liquid Glass effects." "avoid overcrowding or layering Liquid Glass elements on top of each other."
- HIG Materials: "Don't use Liquid Glass in the content layer." "Use the regular variant … when components have a significant amount of text, such as alerts, sidebars, or popovers."
- HIG Menu bar, menu bar extras: "Display a menu — not a popover — when people click your menu bar extra. Unless the app functionality you want to expose is too complex for a menu, avoid presenting it in a popover." "Avoid relying on the presence of menu bar extras."
- HIG Popovers: "Avoid making a popover too big." "Provide a smooth transition when changing the size of a popover." "Avoid using a popover to show a warning."
- HIG Settings (macOS): "If your settings window doesn't have multiple panes, use the title App Name Settings." "Dim a settings window's minimize and maximize buttons."

### Render evidence (placeholder: filled after phase 1, before the review starts)

The phase 1 fixtures prototype (artifact §7.1) renders each state from fictional fixture data in the real status item, popover and reopen panel. Captures are taken with `screencapture` from the live desktop, never a simulator or an offscreen render, after the owner grants Screen Recording permission to the capturing tool (System Settings, Privacy & Security, Screen & System Audio Recording). Each file is stored at the path below and listed in `.considered/menu-bar-popover/renders/RENDER-EVIDENCE.json` (considered render template), validated with `node <skill-dir>/bin/considered.mjs render`. The builder fills only the "Captured" column, the commit and the validation result; it adds no commentary.

**Prototype commit:** `<to be filled>`
**Render evidence validation:** `<to be filled>`
**Display used:** `<model, resolution, scale; whether the status item was visible or the panel was used>`

| Fixture (`-JiraBarFixture`) | Presentation | Light | Dark | Captured |
| --- | --- | --- | --- | --- |
| `normal` | popover | `renders/normal-light.png` | `renders/normal-dark.png` | no |
| `exceptions` | popover | `renders/exceptions-light.png` | `renders/exceptions-dark.png` | no |
| `allClear` | popover | `renders/allClear-light.png` | `renders/allClear-dark.png` | no |
| `stale` | popover | `renders/stale-light.png` | `renders/stale-dark.png` | no |
| `empty` | popover | `renders/empty-light.png` | `renders/empty-dark.png` | no |
| `unconfigured` | popover | `renders/unconfigured-light.png` | `renders/unconfigured-dark.png` | no |
| `loading` | popover | `renders/loading-light.png` | `renders/loading-dark.png` | no |
| `offlineWithinBudget` | popover | `renders/offlineWithinBudget-light.png` | `renders/offlineWithinBudget-dark.png` | no |
| `offlinePastBudget` | popover | `renders/offlinePastBudget-light.png` | `renders/offlinePastBudget-dark.png` | no |
| `signInRejected` | popover | `renders/signInRejected-light.png` | `renders/signInRejected-dark.png` | no |
| `capped` | popover | `renders/capped-light.png` | `renders/capped-dark.png` | no |
| `cappedNoneNeedYou` | popover | `renders/cappedNoneNeedYou-light.png` | `renders/cappedNoneNeedYou-dark.png` | no |
| `unrankedPriority` | popover | `renders/unrankedPriority-light.png` | `renders/unrankedPriority-dark.png` | no |
| `identityChecking` | popover | `renders/identityChecking-light.png` | `renders/identityChecking-dark.png` | no |
| `accountNotConfirmed` | popover | `renders/accountNotConfirmed-light.png` | `renders/accountNotConfirmed-dark.png` | no |
| `moveNotAccepted` | popover | `renders/moveNotAccepted-light.png` | `renders/moveNotAccepted-dark.png` | no |
| `findUnlistedKey` | popover | `renders/findUnlistedKey-light.png` | `renders/findUnlistedKey-dark.png` | no |
| `longStrings` | popover | `renders/longStrings-light.png` | `renders/longStrings-dark.png` | no |
| `detailOneLine`, `detailSixLine` | popover | `renders/detailOneLine-light.png`, `renders/detailSixLine-light.png` | — | no |
| `exceptions` | reopen panel | `renders/exceptions-panel-light.png` | `renders/exceptions-panel-dark.png` | no |
| `allClear` | reopen panel | `renders/allClear-panel-light.png` | `renders/allClear-panel-dark.png` | no |
| status item close-ups: count, "N+", mark alone, "0+", dim, "!" | menu bar | `renders/status-<variant>-light.png` | `renders/status-<variant>-dark.png` | no |
| status item close-ups, grayscale | menu bar | `renders/status-<variant>-light-gray.png` | `renders/status-<variant>-dark-gray.png` | no |

### Component and library evidence

Not applicable: the artifact selects only platform components (AppKit, SwiftUI); no third-party UI component library is involved. Platform availability facts are frozen above.

## Steelman (`EVAL-16`)

The builder leaves this empty. The reviewer fills it after the structure pass.

```text

```

## Required reviewer output

Write `.considered/menu-bar-popover/REVIEW.json` from the considered skill's `assets/templates/REVIEW.json`, replacing the stale file there without reading it, with `reviewPass` set to `follow-up`, `reviewScope` set to `render-and-source` when the "Render evidence" section lists captured files (otherwise `specification-only`), and each screenshot you relied on listed in `artifact.previewEvidence`. Each finding must include ID, severity, rule, description, evidence, exact fix, and effort. End with the gate (combine with `node <skill-dir>/bin/considered.mjs gate <report.json...> --review .considered/menu-bar-popover/REVIEW.json`), weighted score if scorable, ordered fix list, working elements, and scope limitations.
