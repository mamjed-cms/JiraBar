# Considered review packet v1

Prepared by the build context on 2026-12-22 for revision 4 and frozen, except for the "Render evidence" section, which the builder fills with the render files, the prototype commit and the validation result only, before the review starts. It contains evidence, not a defense of the design. Every snapshot below is copied from the workspace files named in each heading as of this date; the reviewer does not need those files, and must not request the builder's reasoning.

## Reviewer instructions

Review the artifact adversarially: find reasons it fails. Judge the artifact and evidence, not presumed intent. Do not request the builder's reasoning. Run the pass order and gate in the considered skill's `references/critique.md`, routing to `references/accessibility.md`, `references/states.md`, `references/actions.md` and `references/hierarchy.md` only as findings require. Run every pass on the whole artifact; do not limit the review to what changed. Produce at least five findings including one S2 or higher unless the review scope is blocked. Fill the steelman section below. Name what works so later fixes do not regress it.

This is a fresh, rendered review of revision 4 of the artifact. The window's layout was redesigned by owner decision (OD-V1 to OD-V3 in the Frame snapshot): earlier reviews graded a different layout. They exist in the workspace (`REVIEW.r1.json`, `REVIEW.r2.json`, and the current `REVIEW.json`, all marked stale) and are not part of this packet: do not open any of them or use their findings. The artifact's §15 lists what changed between revisions; it is a change record, not evidence that anything works.

The job record is `record: hypothesis`: run `JOB-12` (every product behaviour the artifact states must trace to the Product context snapshot below, or to an owner decision `OD1` to `OD12` or `OD-V1` to `OD-V3` in the Frame snapshot, never to the job trace). The owner decisions are product decisions supplied by the owner; the anatomy built around them (header, gear menu, row contents, sections) is the artifact's own and is open to critique. Judge visual, responsive, contrast and render accessibility gates only from the attached renders and the attested `RENDER-EVIDENCE.json`, within the limits stated for each render kind below. If the "Render evidence" section is still empty when you start, the review scope is specification-only: mark those gates `blocked`, never `pass`, and say so in `limitations`. Renders show fictional fixture data; judge the surface, not the sample values.

## Review identity

**Surface id:** `menu-bar-popover`
**Review pass:** initial (revision 4, rendered; the layout is new, so no earlier finding carries over)
**Fresh context:** to be set by the reviewer (`true` only if the reviewer has not seen the build conversation)
**Review scope:** `render-and-source` when the renders below are attached (the source is the specification plus the rebuilt phase 1 prototype); otherwise `specification-only`
**Artifact under review:** `.considered/menu-bar-popover/DESIGN.md` (the whole file: §1 contract fields, §2 layout, §3 state matrix and precedence, §4 copy, §5 accessibility, §6 architecture, §7 build plan and §7.1 prototype brief and rebuild checklist, §8 open questions, §9 outcomes, §10 decisions, §11 supersession ledger, §12 to §14, §15 change record), plus the renders listed below
**Preview or screenshot evidence:** pending: the "Render evidence" section lists the snapshot-mode renders (offscreen, no permission needed) and the optional live captures
**Contract placement:** sidecar (`.considered/menu-bar-popover/CONTRACT.md`); in the prototype, the same block sits in a `/* */` comment at the top of the popover root view file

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
P17 Each transition Jira returns carries its target status as `to` (status name, id, statusCategory), in the search's expand=transitions payload as well as the transitions endpoint. A transition POST answers 204 on success. Cloud documents 400 (no transition given, no permission to transition, or a field not on the transition screen), 401 (credentials incorrect or missing), 404 (issue not found, or the user cannot view it) and 409 (conflicting update). Data Center 12.0 documents 400 (transition not valid, or no permission), 404 (issue does not exist) and 500 (incorrect transition id). JiraBar decodes only the transition name and id today.
P18 On Cloud, GET /rest/api/3/myself returns the signed-in user, including accountId; issue assignee objects carry accountId. JiraBar calls /myself only as the Cloud credential probe today and decodes no accountId.
P19 Data Center documents the X-AUSERNAME response header as the username of the authenticated user, or 'anonymous'; user objects carry the username as name. JiraBar reads the header only in the Server credential check, which avoids /myself because it returns 401 on some Server instances with valid PATs (source comment).
P20 Data Center documents GET /rest/api/2/myself ("Get currently logged user"; "cannot be accessed anonymously"), returning a UserBean with the username as name. The Server credential check accepts a successful search that carries no X-AUSERNAME header, and the Server username is stored as jiraServerUsername (used for basic auth only).
P21 Projects: Cloud GET /rest/api/3/project/search (paginated; query matches key or name; maxResults at most 100); Data Center GET /rest/api/2/project (unpaged) and /rest/api/2/projects/picker. JiraBar calls none of these today. (Settings surface facts.)
P22 Issue types: Cloud GET /rest/api/3/issuetype, Data Center GET /rest/api/2/issuetype and /issuetype/page. (Settings surface facts.)
P23 Priorities: Cloud GET /rest/api/3/priority/search (paginated); Data Center GET /rest/api/2/priority and /priority/page; each priority has id and name. (Settings surface facts.)
P24 Status categories: Cloud GET /rest/api/3/statuscategory and Data Center GET /rest/api/2/statuscategory list them with id, key, name, colorName; Data Center: every status belongs to one of To Do, In Progress and Done, which cannot be added or removed.
P25 Favourite filters: Cloud GET /rest/api/3/filter/favourite, Data Center GET /rest/api/2/filter/favourite; each filter has id, name, jql, viewUrl, searchUrl, favourite. (Settings surface facts.)
P26 Cloud search requires a bounded query (unbounded example "order by key desc"; bounded "assignee = currentUser() order by key"); ORDER BY takes at most 7 fields; 400 if the search request is invalid. Data Center answers 400 for a problem with the JQL and documents no bounded-query rule.
P27 JQL clauses documented by both references (assignee is empty, watcher = currentUser(), reporter = currentUser(), resolution = unresolved, project, issue type, priority, due, updated with quoted relative values, startOfDay(), endOfDay("inc"), filter = <id>); currentUser() works only for a logged-in user. (Settings surface facts.)
P28 Rate limiting: Cloud answers HTTP 429 when a limit is exceeded and apps should respect Retry-After; Data Center, with rate limiting on, answers 429 with a retry-after header. JiraBar does not decode a 429 or read either header today; Alamofire's validation error is shown.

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
Anti-references: loud red badges for routine counts; nested cards with outlines; hover-only controls; a false "You're all caught up" when the last refresh failed; colour-only status.
Out of scope: issue editing beyond workflow transitions, comments, creating issues in-app (stays a browser link), multi-account, widgets, Live Activities, history views, a daily report.

Constraints:
Data: one JQL search per refresh; maxResults caps the set; no updated, priority, duedate, or statusCategory decoded today; an empty stored query runs "My open issues" (DefaultQuery.myOpenIssues, owner decision OD-Q7 in settings/FRAME.md), so an empty query is not "not set up".
Data: Cloud uses REST v3 search/jql, Server REST v2 search; transitions always v2.
Platform: macOS 26.0 minimum; accessory app; sandbox with network.client only. AppDelegate is the coordinator for the status item, timer and refresh.
Performance: refresh is a single request; transitions come via expand, not per-issue calls.
Brand: template Jira mark in the menu bar; system appearance elsewhere.
Compliance or accessibility: secrets in Keychain only; VoiceOver labels exist on rows, symbols and preference controls.
Delivery: closure-based Alamofire; no new Defaults keys without need; keep existing key names.

Assumptions: A1 the query the performer chooses mostly returns issues assigned to them (the default "My open issues" does; the settings filters can also show unassigned issues or anyone's); since the owner decision of 2026-12-22 menu-bar-popover checks the assignee itself (P18, P19), so A1 affects only which issues are listed. A2 duedate, priority, updated and status.statusCategory are present on both Cloud and Server search responses when requested.
Blocking facts: none.
```

### Frame (snapshot of `.considered/menu-bar-popover/FRAME.md`)

```text
Route: frame x operate x existing. Delivery: specification. Status: ready. Revised 2026-12-22 (revision 4).
The surface is the status item plus the compact window it opens. It replaces the NSMenu built in AppDelegate.makeMenuItems.

Brief score: PS1 1, PS2 2, PS3 2, PS4 1, PS5 1, PS6 2, PS7 2, PS8 1. Total 12/16. Gate: proceed.

Decision: The developer decides which open issue to pick up next, or that nothing needs them yet, within a glance of a few seconds, using the issues their query returns with Jira's status, due date, priority and last-change time; being wrong costs a focus-breaking trip to Jira in the browser, or starting the wrong work while a due issue waits.
Human goal: complete.
Observable finish: the developer opens the chosen issue in Jira, or moves it to its next status, or closes the window knowing nothing needs them, without opening Jira's issue search.

Mode: operate. Surface route: existing. Dashboard type: operational (compact variant).
Mode collision: start-of-day review by status is the same operate task over the same list, served by the status sections below the exceptions. Settings, history and About are separate windows.
Container: a popover-style window (it needs a freshness line, a selected issue that expands in place with its own controls, type-to-find with keyboard focus, and in-place transition results, which an NSMenu cannot hold); a compact NSMenu on secondary click for the short command list (Refresh, Settings, Help, About, Quit, update).

Question inventory:
Q1 P0 Which issue needs me first? | pick it up now, or keep scanning | every open | default | O1, O2
Q2 P1 Do I need to look right now? | open the window or stay in the current task | every glance | default (status item) | O1, O5
Q3 P1 Is this current enough to trust? | act on the list, or refresh or fix sign-in first | every open | default | O3
Q4 P1 What else is on my plate, by stage? | choose among ordinary work | most opens | default | O2
Q5 P1 Where is the issue someone just mentioned? | open it by key or title words | after a ping | default (typing opens find; no click, OD-V2) | O4
Q6 P2 Why does it need me? | trust the ranking, or override it | every exception | default (marks on rows; words in the expanded row) | O1
Q7 P2 Can I move it on from here? | change status without opening Jira | after finishing work | default (one control in the expanded row) | O6
Q8 P2 What changed since I last looked? | re-read a changed issue before picking | some opens | default, passive marker | O7
Q9 P3 Am I seeing everything my query matches? | widen the query or open the rest in Jira | when capped | conditional | O3

Object model:
Issue | identity: summary, with key as the spoken handle | attributes: needs-you reasons; assigned to the signed-in user or not; status and its stage; due date; priority; last changed in Jira (updated); key; type; project; assignee or "Unassigned" | states: to do, in progress, done, unknown; local: new to the list, changed since last look, moving, moved, move failed | in one project; offers zero or more transitions | open in Jira; move to a status
Snapshot | the configured site plus the query, for one signed-in account | last successful fetch time; capped flag and total; issue count; signed-in identity (known, checking, or not confirmed) | unconfigured, first load, fresh, refreshing, failed within budget, stale, offline with cache, unavailable without cache, sign-in rejected, query rejected, identity checking, account not confirmed | holds issues | refresh now; open settings
Transition | name | id; target status (to, P17) | available, pending, succeeded (still listed, left the list, refresh failed), failed (needs fields, sign-in rejected, conflicting change, not accepted, not found, offline, lost contact) | belongs to an issue | move
Find text | typed text | key-shaped or words | closed, empty, matches, exact key, no match, key not in list | filters the issue list and sets the selection; opened by typing or ⌘F (OD-V2) | open the key in Jira; clear and close

Where the evidence disagrees:
Changes split (missing changes named as a struggle and a done criterion; the owner dropped "notice changes quietly"): pull, never push. A row that entered the list, or whose Jira change time is later than the moment the window last closed, carries a passive marker ("New", "Changed"). Markers never post a notification, never change the status item, never make an issue "need you", and clear when the window closes. Resolved 2026-12-22: the owner chose to ship the markers this way.
Transitions split (status change is tedious; not a done criterion): Move stays one control in the expanded row and one entry in each row's context menu; never primary, never visible on every row.
Notifications split (notifications are the alternative that would win; noise is a worry): no new notification types; in-place feedback for a background refresh or a move while the window is open; existing notification only when the window is closed by then. Background offline failures never notify (OD8); a user-clicked Refresh that fails always notifies (OD8, owner commit 708b3ef).

Candidate elements: keep the selected issue expanded in place (default: the first issue that needs you; OD-V1), the status item value, the header anchor ("2 need you" or the state's statement), the status line, the issue list ("Needs you" first, then status sections by stage), the find field opened by typing or ⌘F (OD-V2), due and priority marks on rows with the reason in words in the expanded row, the Move control (one level deep), the passive marker, the capped notice (only when capped). Delete: the fixed detail panel above the list (OD-V1), the key on collapsed rows (OD-V3), the reason label on rows, alphabetical status order, the 50-character summary cut with a hover-only tooltip, the "Transition to..." header item, the transition success notification while the window is open, issue description, comments, attachments, copy key or link. Replace: the sync rail and command rail with one header (status line, anchor, gear menu). Move to overflow: "Open Search results". Keep as P4: Create issue, Help, About, Quit, update notice (last).

Owner decisions carried as constraints: never blank (old content until new is ready); update notice stays last (last row of the window, last item of the gear menu and the secondary-click menu); restored "project" and "hash" icons (in the expanded row's metadata line); no repeated notifications; failed refresh keeps last good count and content; "Unassigned"; no Dock icon; adaptive grey secondary text; reuse open windows; VoiceOver labels; ⌘, for Settings; "N+" capped count. Superseded by OD3: row click opens the browser (current behaviour). Superseded by OD1: total count in the status item (current behaviour).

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
OD11 The status item dims for an offline failure only once the data is past its freshness budget, never on the first failed refresh.
OD12 Top priorities are the Jira default names Highest, High, Blocker and Critical. Other names keep the lower-bound treatment.

Owner design decisions, 2026-12-22 (elicited (owner); the owner judged the built phase 1 prototype visually cluttered and named Things and a calm calendar menu bar popover as references). They override the dealt depth strategy (master-detail-split); the override is recorded in the Structure snapshot and the hand is not rerolled. The rest of the anatomy is the artifact's response to these decisions, not an owner decision itself.
OD-V1 Things-style layout with inline detail. The fixed top detail panel is removed; the selected row expands in place. (Owner's do-not list: no Things checkboxes or branding, no opaque white cards or custom content backgrounds, no glassEffect on content, no dimming behind the expansion, no per-project colours; native system popover glass only.)
OD-V2 Type-to-find. There is no find field at rest; typing a letter or ⌘F swaps the header anchor for a find field, and Esc clears it and restores the anchor. Find still matches issue keys and summaries, and the existing selection and Return rules still apply.
OD-V3 The issue key is not on collapsed rows. It shows in the expanded row and in find results.

Assumptions:
A1 (product) the query returns the performer's own issues; since OD2 it affects only which issues are listed.
A2 (product) duedate, priority, updated and status.statusCategory are returned on Cloud and Server when requested.
A5 an issue needs you when it is assigned to the signed-in user (A17), its stage is not done, and Jira says it is overdue, due within the next 2 days (A18), or at a top priority; "High or Highest, or equivalent" is read as "Highest" and "High" plus "Blocker" and "Critical", case-insensitive (confirmed by OD12). The other default names ("Medium", "Low", "Lowest", "Major", "Minor", "Trivial") are recognised as not top. Any other name is unranked: an unranked issue of yours never enters "Needs you", but it makes the count a lower bound ("N+" or "0+") and the all-clear names it.
A6 freshness budget: stale once the last successful fetch is older than twice the refresh interval, never sooner than 10 minutes; never rendered as copy.
A7 window width 380 pt; height grows with content (the header, the collapsed list, one expansion's height reserved whenever any issue row is listed, the update row) to the smaller of 620 pt or the visible screen height minus 80 pt, then scrolls.
A8 find filters the cached list only, by key prefix or summary words, and offers "Open KEY in Jira" for key-shaped text; no server text search.
A9 (owner-approved, OD5) the last good snapshot (issues, fetch time, capped flag, seen baseline, and a SHA-256 digest of the signed-in identity, never the plain identifier) is cached as a file in the app's sandbox container, never containing credentials, discarded when the site or query changes, when the account changes, and on sign-out.
A10 primary click toggles the window; secondary click or Control-click opens the compact command menu.
A11 on open, the first issue in "Needs you" is selected and expanded in place; with none, nothing is selected, no row is expanded and the anchor states the all-clear. This default applies only on open and after find is cleared; when a selected issue leaves the list, selection (and the expansion) moves to a neighbouring row and falls to none only when no rows remain.
A12 default maxResults stays at the owner's stored value; ranking runs only on fetched issues and says so when capped.
A17 (OD7) "assigned to you" is decided without an extra request per refresh once the identity is known. Cloud: assignee.accountId equals accountId from GET /rest/api/3/myself (P18), fetched at launch before the first search and on a site or credential change. Server/Data Center: assignee.name equals the X-AUSERNAME header of the same search response (P19), case-insensitive; when the header is absent, the configured username (jiraServerUsername, P20, A23) is used, and with no configured username GET /rest/api/2/myself (P20) is tried. The identity's digest is cached (A9). While unknown, the probe re-runs before each refresh; after 3 consecutive refreshes whose search succeeded but whose probe failed, or at once when the Server answers /myself with 401 and gives no header, the account counts as not confirmed. Assumed to hold on older Server releases.
A18 (owner-confirmed, OD9) "due within the next 2 days" means a due date on or before today + 2 local calendar days: today, tomorrow and the day after, plus overdue.
A19 activation can be handed back on close: record NSWorkspace.shared.frontmostApplication before NSApp.activate(), then call activate(from:options:) on that app (documented as a request the system may refuse), falling back to NSApp.hide(_:); whether macOS honours the request every time is not documented.
A20 a menu opened from a key press with NSMenu.popUp(positioning: nil, at:in:) has no item highlighted until ↓ or ↑; Apple documents positioning, not highlighting.
A21 opening JiraBar from Spotlight (⌘Space, "JiraBar", Return) or with open -a while it runs delivers the reopen event to applicationShouldHandleReopen(_:hasVisibleWindows:); Apple documents the event for a Finder double-click and the Dock only; JiraBar has no Dock icon.
A22 NWPathMonitor reports a satisfied path when the network returns after sleep or loss, and an unsatisfied path while there is none; a request sent right after the path returns can still fail (DNS not ready, captive portal).
A23 on Server, when the response carries no X-AUSERNAME, the configured username (jiraServerUsername) equals the assignee's name (case-insensitive).
A24 (OD-V2) the window's local key monitor (NSEvent.addLocalMonitorForEvents(matching:handler:), documented as receiving copies of events "prior to their dispatch", a nil return stopping dispatch) sees a typed letter before the list's table view does, so the list's type-select (NSTableView.allowsTypeSelect, true by default; SwiftUI exposes no documented way to turn it off) never receives it. The handler is documented as not called for events consumed by nested tracking loops such as menu tracking. With an input method that composes text, the first keystroke is taken as its raw character.
A25 (OD-V1) moving the selection with ↑↓ while the expansion follows it reads as calm, not as jitter, when the newly selected row's top edge is held in place and the expand and collapse share the system default animation. Wrong: held-arrow scanning lurches; the fallback (expand only on click or Space) costs one key per issue.
A26 with macOS Keyboard navigation on, Tab reaches the "Move to…" and "Open in Jira" buttons inside the expanded list row; Apple documents no key-view rule for controls inside SwiftUI List rows. Wrong: they are reached by → and Return (both keyboard modes) and by VoiceOver, not by Tab.
Blocking facts: none. Open owner questions (capped-set guidance, the update notice in the gear menu, overdue red text that misses contrast) are nonblocking, each with a recommended answer the prototype builds.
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
Revised 2026-12-22 (revision 4): owner decisions OD-V1 to OD-V3 replace the detail panel with a row that expands in place, put find behind typing, and take the key off collapsed rows; one header replaces the sync rail and the command rail. Zones gain E10; the contract changes.

Assigned hand (roll --mode operate, method: script; first of two hands drawn in one command, assignment fixed before drawing):
  Organizing axis  object-dossier       Object Dossier: organized around one named issue at a time: identity, state, why it needs you, available decisions, as a complete case. Override: none; the expanded row is the complete case.
  Depth strategy   master-detail-split  Master Detail Split: list and selected issue's detail visible together; choosing a row changes only the detail; list order, scroll and find text stay put. Override: OVERRIDDEN by OD-V1. The detail is no longer a separate pane: the selected row expands in place by a fixed four lines. Still holds: list order and find text never change on selection; issue actions live with the issue, list actions with the list. No longer holds: choosing a row changes the list's geometry (rows below the expansion move), so scroll compensation keeps the newly selected row's top edge in place.
  Framing          exception-first      Exception First: opens on what needs you (overdue, due, top priority, or a sync problem) before ordinary work; with no exception, a scoped, timed all-clear. Override: none.
  Direction        bloomberg-terminal-1990s  Skeleton only: keyboard-addressable functions (type a key, press Return), synchronized panes, one-line density with tabular numerals, persistent status rail and command rail, change-local animation. Palette and type not carried: the owner brief pins native macOS 26 appearance. Override: partly overridden by OD-V1 and OD-V2. Kept: type a key and press Return, one-line rows with tabular numerals, change-local animation. Removed: synchronized panes, the status rail and the command rail.
  Key: cns-94nz884v/0. Rerolls: none (the override is an owner decision, not a reroll).

Zone map:
  A "What needs me now"       Q1, Q2, Q3, Q6, Q7 | E1, E2, E3, E6, E7, E10 | Issue (selected), Snapshot | the status item answers before any click; on open the header's status line (loud only when the data is not current) sits above the anchor, which states the verdict; directly below, the first "Needs you" row opens expanded (E1)
  B "Everything on my plate"  Q4, Q5, Q8, Q9     | E4, E5, E8, E9     | Issue (collection), Find text | the rest of the list: other "Needs you" rows, status sections in stage order (done-stage collapsed), capped notice; find replaces the anchor directly above the list it filters
  Zone headings are structure labels and never render. Rendered section titles: "Needs you", Jira's status names. Zones are structural, not screen regions: E1 is drawn as the expanded first row of E4's "Needs you" section.

Hierarchy:
  E1 P0 Selected issue, expanded in place: the row line (summary up to 2 lines, semibold, in the system selection), then four fixed lines: status and "Move to…"; due and priority in words; "Changed in Jira …"; key, assignee, type and project with "Open in Jira". Position 1 + weight 1 + whitespace 1 + enclosure 1 (system selection) + accent 1 = 5. The first "Needs you" row under the anchor, pre-expanded on open; ↑↓ move the selection and the expansion together; with no issue selected nothing is expanded and the anchor carries the statement.
  E2 P1 Status item value: Jira mark plus the needs-you count, or the mark alone only when it is verified that nothing needs you (OD1, OD6); dimmed, "0+" or "!" otherwise (OD6, OD7). Always visible in the menu bar. Never animates on routine refresh.
  E3 P1 Status line (header, first line): age of last successful fetch, refresh in progress, or the sync problem and its fix. Quiet .footnote .secondary when fresh; becomes the attention line (symbol, primary semibold text, C1 button) when stale, past the budget, rejected or unconfirmed.
  E4 P1 Issue list: "Needs you" first, then one section per Jira status in stage order, each titled in bold with a faint count; done-stage sections collapsed on open. One issue appears once; one-line rows with no separators.
  E5 P1 Find field. Absent at rest; typing a letter or digit, or ⌘F, puts it in the anchor's place, directly above the list it filters (OD-V2); Esc clears it and restores the anchor.
  E6 P2 Due and priority marks: trailing due on rows ("Today", "Mon", "2d late"; red only when overdue, on an unselected "Needs you" row), priority mark (chevron.up.2) on top-priority rows; the reason in words on E1's second line and in the row's accessibility label.
  E7 P2 Move control ("Move to…" menu of Jira's transitions). E1 line 1, beside the status; also in each row's context menu.
  E8 P2 New or changed marker. A small dot in the leading gutter of any row; the word "New" or "Changed" at the end of E1 line 1. Passive (OD4); never notifies, never changes E2.
  E9 P3 Capped-list notice. Last row of the list, only when capped.
  E10 P1 Header anchor: "2 need you", "At least 2 need you", the all-clear statements, or the state's statement headline; a statement's body and buttons sit at the top of the list region. Position 2 + size 2 = 4. Past tense when the data is past its budget; replaced by E5 while find is open.
  C1 P4 Attention-line button ("Refresh", or the state's fix button "Open Settings") and refresh progress; trailing end of the status line, before the gear; only in attention states and while refreshing.
  C2 retired in revision 4 (Settings button merged into C3 as "Settings…"; ⌘, unchanged).
  C3 P4 Settings and more menu: gear button top trailing of the header, ⇧⌘M, one AppKit menu: Refresh, Settings…, Find, Open search results, Create issue, JiraBar Help, About JiraBar, Quit JiraBar, update notice last when present.
  C4 P4 Update notice, last row of the window, conditional. C5 P4 Secondary-click command menu on the status item (Refresh, Settings…, JiraBar Help, About JiraBar, Quit JiraBar, update notice last).
  Encoding: only E1 exceeds 4 points; the anchor is the largest type but carries 4. Accent marks only "Open in Jira" and the selected row; red only overdue due text on unselected "Needs you" rows.

Actions:
  A1  S1 primary   Open in Jira         safe        prominent button, Return, double-click; bottom trailing of E1; absent with no selection, when Return activates the statement's default (prominent) button if it has one
  A2  S1 tertiary  Refresh now          safe        gear menu item and ⌘R always; a labelled "Refresh" button (C1) in the attention line when the data is stale or past its budget; progress in C1's slot; repeats ignored
  A3  S1 tertiary  Open Settings        safe        gear menu item "Settings…", ⌘,; the same action is every state's fix button, labelled "Open Settings", which focuses the field the state names
  A12 S1 overflow  Find                 safe        gear menu item, ⌘F; typing a letter or digit also opens it, seeded with that character; unavailable only in the no-list states
  A4  S1 overflow  Open search results  safe        gear menu; E9 link
  A5  S1 overflow  Create issue         safe        gear menu
  A11 S1 overflow  JiraBar Help         safe        menu item, ⌘?; gear menu and secondary-click menu, before About; opens the README the owner chose (OD10)
  A6  S1 overflow  About JiraBar        safe        gear menu
  A7  S1 overflow  Quit JiraBar         reversible  gear menu, ⌘Q, last group
  A8  S3 secondary Move to status       reversible (Jira-dependent)  bordered button in E1 line 1 opening an AppKit menu of Jira's transitions (click, or → from the list or an empty find field); from the keyboard ↓ highlights a transition and Return commits, nothing highlighted until then; absent with no transitions; pending "Moving to In Review…" (the transition's target status)
  A9  S4 overflow  Open in Jira         safe        row context menu
  A10 S4 overflow  Move to status       reversible (Jira-dependent)  row context submenu; choosing a transition first selects that row (which expands it), so pending and outcome show in E1 as for A8
  Moves are pessimistic: no optimistic success, no in-app undo, no copy claiming either. A keyboard user must highlight a transition with ↓ before Return commits.

Layout and state plan:
  NSPopover anchored to the status item, 380 pt wide, when opened by a click on the status item; when opened by a reopen (Finder or Spotlight), the same content in a panel at the top trailing corner of the active screen. Height computed when it opens (header, the collapsed list, one expansion's height reserved whenever any issue row is listed, the update row, up to min(620 pt, visible screen height − 80 pt)) and then fixed while open; the list scrolls inside it; the header (status line, anchor or find field, gear) never scrolls. Selecting, expanding, filtering, refreshing or moving never resizes the window.
  Reading order: status line (E3) with C1 → gear (C3) → anchor (E10) or find field (E5) → statement block (when the state has one) → list (E4: "Needs you" with E1 expanded first, status sections in stage order, done-stage sections collapsed, capped notice E9) → update notice (C4). VoiceOver follows the same order. Keyboard focus starts in the list, on the pre-expanded row (or on the list with nothing selected); Tab follows this order and wraps.
  Default disclosure: one row expanded (the first "Needs you" row; none when nothing needs you); done-stage sections collapsed; find closed. Conditional: E9, C1, C4, the statement block. Move one menu deep.
  Responsive: on short displays the list shrinks first; the header keeps its lines. The expansion's added lines are fixed at four; the expanded summary shows at most 2 lines with the full text in the accessibility label and in Jira; collapsed rows truncate the summary at the tail. At the largest text sizes the reserved expansion height is computed from the text size on open; tiers never reorder.
  Data regions: one snapshot, one source; budget per A6, never rendered.
  States summary: cached content first; first load without cache shows a placeholder anchor and three placeholder rows, and typing still opens find for issue keys; a failure inside the freshness budget is named quietly in the status line, and only past the budget does it escalate, dim the status item and turn the anchor to the past tense; rejected sign-in, rejected query and an account JiraBar cannot confirm escalate at once, one condition at a time in a fixed precedence; unavailable-without-cache replaces the list with the cause and one fix; an unknown signed-in identity lists issues by stage with no "Needs you" while JiraBar retries, then offers a sign-in remedy; capped puts "At least" in the anchor, "first {n} shown" in the status line and E9 last; no transitions hides A8; each class of move failure names its remedy inside E1; a moved issue that leaves the list is confirmed in the status line; selection never falls to none while rows remain; a collapsed section expands when the selection enters it.

Deleted or deferred:
  alphabetical status grouping (deleted); 50-character summary cut with hover-only tooltip (deleted; E1 shows two summary lines with the full text in its accessibility label); "Transition to..." header item (deleted); transition success notification while the window is open (deleted; still posted if closed); top-level "Open Search results" (moved to overflow); issue description, comments, attachments (deleted); copy key or link (deleted); fixed-height detail panel above the list (deleted, OD-V1); find field always present (deleted, OD-V2); issue key on collapsed rows (deleted, OD-V3); reason label on rows (deleted; the trailing due and priority mark carry it); sync rail and command rail (deleted; one header replaces both); capped qualifier on the "Needs you" header (deleted); stage symbol on section headers (deleted); change notifications (deferred); widget, Live Activity (deferred); detached popover panel (deferred).

Principles applied (as recorded in STRUCTURE.md):
  IA-17 default render answers Q1 to Q4 with no click beyond opening, and Q5 by typing, with no click; Move is the only one-level disclosure.
  IA-08 zone A is the three-second read (status item, status line, anchor, the expanded first row).
  IA-21 the find field takes the anchor's place directly above the list it filters; the status line above it is not filtered.
  IA-20 selecting a row expands it in place; "Open in Jira" is the only context change.
  COMP-14 Move and the gear menu are native menus, never a second popover; Settings and About open as windows.
  IA-04 rows lead with the summary, which gets the width the key and reason gave up; the key is in the expanded row, the row's accessibility label and find results (OD-V3).
  IA-05 every row carries its stage symbol; status-section rows sit under their status title, and the expanded row shows the status name; collapsed "Needs you" rows carry the status name only in their accessibility label (a recorded width trade-off).
  HIER-13 the anchor .title2 semibold against section titles .body semibold and rows .body regular; the expanded row set apart by the system selection, its semibold summary and its indented lines.
  HIER-04c due and priority marks carry no fill, border or badge; the one colour is red on overdue due text.
  MODE-08 the header is monochrome; accent only on "Open in Jira" and selection.
  MODE-09, MODE-10 native ground, controls and system popover glass; the dealt direction lands as the keyboard function model and one-line tabular density; its rails are removed by owner decision.
  DASH-08 the status item does not animate or change shape on a routine refresh.
  ACT-12, ACT-13 "Open in Jira" bottom trailing in the expanded row; Move lists Jira's transitions in Jira's order; the gear menu orders Refresh, Settings, Find, then Jira links, then Help and About, then Quit.
  ACT-18 moves wait for Jira; outcome only after the response.
  HON-04 success reads "Moved to In Review" from the status Jira reports after refresh; a moved issue that leaves the list reads "Moved ABC-123. It's no longer in your list."
  STATE-03 every failure line names the cause and one fix ("Jira didn't accept your email and API token." with "Open Settings").
  A11Y-07, A11Y-08 every action has a key path with macOS Keyboard navigation on and off; Tab follows the visual order; typed letters open find before the list's type-select sees them; activation returns to the previous app when the window closes; refresh results, failures and move results are announced.
  DASH-18 no hover-only information.
```

### Canonical contract (`.considered/menu-bar-popover/CONTRACT.md`)

```text
CONSIDERED-CONTRACT v1
THESIS:     The window opens on a one-line verdict and the issue that needs you first, already expanded in place at the top of a calm list; it refuses the flat alphabetical menu where urgent and ordinary issues look the same.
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
  A "What needs me now" :: Q1,Q2,Q3,Q6,Q7 :: E1,E2,E3,E6,E7,E10
  B "Everything on my plate" :: Q4,Q5,Q8,Q9 :: E4,E5,E8,E9
HIERARCHY:
  P0 E1 - the issue that needs you first, expanded in place under the anchor, answers which issue first and why and carries the open action, so the status item, anchor, list and find all lead to it
  P1 E2, E3, E4, E5, E10
  P2 E6, E7, E8
  P3 E9
  P4 chrome: attention-line button, settings and more menu, update notice, secondary-click menu
ACTIONS:
  S1 primary "Open in Jira" safe
  S1 tertiary "Refresh now" safe
  S1 tertiary "Open Settings" safe
  S1 overflow "Find" safe
  S1 overflow "Open search results" safe
  S1 overflow "Create issue" safe
  S1 overflow "JiraBar Help" safe
  S1 overflow "About JiraBar" safe
  S1 overflow "Quit JiraBar" reversible
  S3 secondary "Move to status" reversible
  S4 overflow "Open in Jira" safe
  S4 overflow "Move to status" reversible
DELETED:    alphabetical status grouping - workflow stage order is the domain order; summary cut at 50 characters with a hover-only tooltip - hover-only information is banned, and the expanded row shows two summary lines with the full text in its accessibility label; Transition to header item - the Move control names its purpose; transition success notification while the window is open - the result shows in place; top-level Open Search results - it is the failure path of the job and moves to overflow; issue description and comments - each would need a request per issue; copy key or link - no evidence supports it; fixed detail panel above the list - the selected row expands in place (owner decision OD-V1); find field at rest - typing or Command-F opens it in the anchor's place (OD-V2); issue key on collapsed rows - it shows in the expanded row and in find results (OD-V3); reason label on rows - the trailing due and the priority mark carry it; sync rail and command rail - one header holds the freshness line, the anchor and one gear menu; capped qualifier on the Needs you header - the anchor says at least and the freshness line and notice say capped
ROLL:       object-dossier, master-detail-split, exception-first, bloomberg-terminal-1990s, cns-94nz884v/0
```

### Evidence and limitations

| Evidence | Location or observation | Limitation |
| --- | --- | --- |
| Render or screenshot | pending: see "Render evidence" below | Until the section below is filled, visual, responsive, contrast and render accessibility gates are `blocked`. |
| Source target | No source is changed by revision 4 of the specification. The revision 3 phase 1 prototype is on `feature/modernize` (latest prototype view commit `3c59380`); revision 4 is built by the artifact's §7.1 rebuild checklist, and that commit is recorded in "Render evidence" when the renders are attached. | Fixture renders show the prototype, not the real-data slice (phase 2). |
| Contract lint | `node <skill-dir>/bin/considered.mjs contract .considered/menu-bar-popover/CONTRACT.md`, 2026-12-22, on revision 4 (SHA-256 `74d89828d9869007d9275e761bf2af47fe82977ff7e9bb4a7d629018c9ec52f1`): "No findings in contract-internal checks", 0 blocking, 0 major, 0 minor. The copies in `STRUCTURE.md` and in this packet are byte-identical to `CONTRACT.md`. | Contract-internal consistency only. |
| Source lint | `node <skill-dir>/bin/considered.mjs lint .considered/menu-bar-popover/DESIGN.md`, 2026-12-22: "No supported source files found". | Not applicable to a Markdown specification. |
| Jobs lint | `node <skill-dir>/bin/considered.mjs jobs lint .considered/JOBS.md --fix-total`, 2026-12-22: 0 leads; jobs-score 6/12. `JOBS.md` is unchanged by revision 4. | Record is a hypothesis from owner interviews (all rows `elicited (owner)`). |
| Accessibility or responsive check | none | Blocked: no render, no VoiceOver or keyboard run yet. |
| Platform API names | Checked against developer.apple.com documentation JSON on 2026-12-22 (tables below; revision 4 rows added at the end). | SF Symbol names were not checkable this way. |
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
| `safeAreaBar(edge:alignment:spacing:content:)`, `scrollEdgeEffectStyle(_:for:)`, `backgroundExtensionEffect()` | 26.0 | Custom bar beside a view; scroll edge effect style; background extension effect. `safeAreaBar(edge: VerticalEdge, …)` (26.0): "displays content above or below the modified view, making space for the content view by vertically insetting the modified view, adjusting the safe area and scroll edge effects to match." "Additionally, it extends the edge effect of any scroll views affected by the inset safe area." |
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
| `NSEvent.addLocalMonitorForEvents(matching:handler:)` (revision 4) | 10.6 | "Installs an event monitor that receives copies of events the system posts to this app prior to their dispatch." "Your handler will not be called for events that are consumed by nested event-tracking loops such as control tracking, menu tracking, or window dragging; only events that are dispatched through the application's sendEvent method will be passed to your handler." |
| `NSTableView.allowsTypeSelect` (revision 4) | 10.5 | "A Boolean value indicating whether the table view allows the user to type characters to select rows." Default true; "Set it to false if you want to disable selecting rows by typing." |
| `selectionDisabled(_:)` (revision 4) | 14.0 | "Adds a condition that controls whether users can select this view", in selectable containers such as `List`. |
| `Section(isExpanded:content:header:)` (revision 4) | 14.0 | Creates a section with the provided section content (with an expansion binding). |
| `NSColor.selectedContentBackgroundColor` (revision 4) | 10.14 | "The color to use for the background of selected and emphasized content." |

Not documented on the pages above, and so not frozen as facts: any API that reports a status item hidden by the notch or a crowded menu bar; whether Spotlight or `open -a` delivers the reopen event to a running app; whether a menu opened from a key press highlights an item; whether macOS grants every activation request; whether a satisfied `NWPath` means DNS and the Jira host are reachable; how SwiftUI's `List` orders its table view's own key handling against a local event monitor beyond the dispatch order quoted above; whether Tab reaches controls inside a SwiftUI `List` row.

Apple guidance consulted (frozen quotes from developer.apple.com, 2026-12-22):
- Adopting Liquid Glass: "In system frameworks, standard components like bars, sheets, popovers, and controls automatically adopt this material." "Avoid overusing Liquid Glass effects." "avoid overcrowding or layering Liquid Glass elements on top of each other."
- HIG Materials: "Don't use Liquid Glass in the content layer." "Use the regular variant … when components have a significant amount of text, such as alerts, sidebars, or popovers."
- HIG Menu bar, menu bar extras: "Display a menu — not a popover — when people click your menu bar extra. Unless the app functionality you want to expose is too complex for a menu, avoid presenting it in a popover." "Avoid relying on the presence of menu bar extras."
- HIG Popovers: "Avoid making a popover too big." "Provide a smooth transition when changing the size of a popover." "Avoid using a popover to show a warning."
- HIG Settings (macOS): "If your settings window doesn't have multiple panes, use the title App Name Settings." "Dim a settings window's minimize and maximize buttons."

### Render evidence (placeholder: filled after the phase 1 rebuild, before the review starts)

Two kinds of render, both from the rebuilt phase 1 fixtures prototype (artifact §7.1), from fictional fixture data. The builder fills only the "Captured" column, the commit, the display line and the validation result; it adds no commentary.

**Kind 1, snapshot renders (required).** The DEBUG build run with `-JiraBarSnapshot <dir>` (artifact §7.1 launch table) draws the window's root view for every fixture offscreen, in light and dark, at 2x scale and 380 pt wide, at the height the window would take on a 900 pt visible screen, and writes `<fixture>-light.png` and `<fixture>-dark.png`; the builder places them in `.considered/menu-bar-popover/renders/`. No Screen Recording permission is involved. What they show: the header, anchor or find field, statement block, list, rows, the expanded row, sections and the update and footnote rows, in the fixture's state. What they cannot show: the popover's Liquid Glass and arrow (the backdrop is `windowBackgroundColor`, so contrast is measured against it, not against the material over a wallpaper), the reopen panel's frame, any `NSMenu` (gear, Move, context, secondary-click), the status item, focus rings, hover and motion. Gates that depend on those stay `blocked` unless Kind 2 covers them.

**Kind 2, live captures (optional).** Only if the owner grants Screen Recording permission to the capturing tool (System Settings, Privacy & Security, Screen & System Audio Recording): `screencapture` on the live desktop, never a simulator. Absent rows below mean "not captured", not "passed".

Every file is listed in `.considered/menu-bar-popover/renders/RENDER-EVIDENCE.json` (considered render template), validated with `node <skill-dir>/bin/considered.mjs render`. Every fixture's pair is in the folder; the table lists the review set the reviewer is expected to open.

**Prototype commit:** `<to be filled>`
**Render evidence validation:** `<to be filled>`
**Display used (Kind 2 only):** `<model, resolution, scale; whether the status item was visible or the panel was used>`

| Fixture (`-JiraBarFixture`) | Kind | What it shows | Light | Dark | Captured |
| --- | --- | --- | --- | --- | --- |
| `normal` | snapshot | one needs you, expanded; status sections; Done collapsed | `renders/normal-light.png` | `renders/normal-dark.png` | no |
| `exceptions` | snapshot | two need you (overdue and Highest; due today), markers, a colleague's overdue issue outside "Needs you" | `renders/exceptions-light.png` | `renders/exceptions-dark.png` | no |
| `allClear` | snapshot | verified all-clear anchor and scope line; no row expanded | `renders/allClear-light.png` | `renders/allClear-dark.png` | no |
| `unrankedPriority` | snapshot | "Nothing found that needs you" with the unranked line | `renders/unrankedPriority-light.png` | `renders/unrankedPriority-dark.png` | no |
| `capped` | snapshot | "At least" anchor, "first {n} shown", capped notice | `renders/capped-light.png` | `renders/capped-dark.png` | no |
| `cappedNoneNeedYou` | snapshot | capped all-clear | `renders/cappedNoneNeedYou-light.png` | `renders/cappedNoneNeedYou-dark.png` | no |
| `stale` | snapshot | attention line with Refresh; past-tense anchor | `renders/stale-light.png` | `renders/stale-dark.png` | no |
| `offlineWithinBudget` | snapshot | quiet failure line, no button | `renders/offlineWithinBudget-light.png` | `renders/offlineWithinBudget-dark.png` | no |
| `offlinePastBudget` | snapshot | escalated failure line, past tense | `renders/offlinePastBudget-light.png` | `renders/offlinePastBudget-dark.png` | no |
| `signInRejected` | snapshot | action-needed line with "Open Settings" over a cached list | `renders/signInRejected-light.png` | `renders/signInRejected-dark.png` | no |
| `queryRejected` | snapshot | attention line wrapping with Jira's message | `renders/queryRejected-light.png` | `renders/queryRejected-dark.png` | no |
| `empty` | snapshot | "Your query returns no issues" statement (owner brief) | `renders/empty-light.png` | `renders/empty-dark.png` | no |
| `unconfigured` | snapshot | "Connect JiraBar to Jira" statement | `renders/unconfigured-light.png` | `renders/unconfigured-dark.png` | no |
| `loading` | snapshot | placeholder anchor and rows | `renders/loading-light.png` | `renders/loading-dark.png` | no |
| `unavailableOffline` | snapshot | no-cache statement with "Try again" | `renders/unavailableOffline-light.png` | `renders/unavailableOffline-dark.png` | no |
| `identityChecking` | snapshot | checking statement above status sections, no "Needs you" | `renders/identityChecking-light.png` | `renders/identityChecking-dark.png` | no |
| `accountNotConfirmed` | snapshot | not-confirmed statement and action line | `renders/accountNotConfirmed-light.png` | `renders/accountNotConfirmed-dark.png` | no |
| `findMatch` | snapshot | find field in the anchor's place; keys trailing; selected match expanded | `renders/findMatch-light.png` | `renders/findMatch-dark.png` | no |
| `findUnlistedKey` | snapshot | "Open ABC-140 in Jira" row, expanded | `renders/findUnlistedKey-light.png` | `renders/findUnlistedKey-dark.png` | no |
| `findNoMatch` | snapshot | no-match line under the find field | `renders/findNoMatch-light.png` | `renders/findNoMatch-dark.png` | no |
| `movePending` | snapshot | "Moving to …" on the expanded row's first line | `renders/movePending-light.png` | `renders/movePending-dark.png` | no |
| `moveNotAccepted` | snapshot | failure copy in the expanded row's lines 2 and 3 | `renders/moveNotAccepted-light.png` | `renders/moveNotAccepted-dark.png` | no |
| `moveSucceededLeftList` | snapshot | status-line confirmation; expansion moved to the neighbour | `renders/moveSucceededLeftList-light.png` | `renders/moveSucceededLeftList-dark.png` | no |
| `doneExpanded` | snapshot | Done section expanded, its title selected | `renders/doneExpanded-light.png` | `renders/doneExpanded-dark.png` | no |
| `longStrings` | snapshot | truncation at every line; wrapped statement headline | `renders/longStrings-light.png` | `renders/longStrings-dark.png` | no |
| `nullFields` | snapshot | no due, no priority, unassigned | `renders/nullFields-light.png` | `renders/nullFields-dark.png` | no |
| `veryMany` | snapshot | 200 issues, scrolling list | `renders/veryMany-light.png` | `renders/veryMany-dark.png` | no |
| `detailOneLine`, `detailSixLine` | snapshot | expansion height with a one-line and a capped summary (compare offsets) | `renders/detailOneLine-light.png`, `renders/detailSixLine-light.png` | `renders/detailOneLine-dark.png`, `renders/detailSixLine-dark.png` | no |
| `exceptions`, `allClear` | live, popover and reopen panel | the real material, arrow and panel frame | `renders/live-exceptions-popover-light.png`, `renders/live-allClear-popover-light.png`, `renders/live-exceptions-panel-light.png`, `renders/live-allClear-panel-light.png` | the same names with `-dark` | no |
| `exceptions` | live, gear menu and Move menu open | the two AppKit menus | `renders/live-exceptions-gearmenu-light.png`, `renders/live-exceptions-movemenu-light.png` | the same names with `-dark` | no |
| status item: count, "N+", mark alone, "0+", dim, "!" | live, menu bar | the six variants, and each in grayscale | `renders/status-<variant>-light.png`, `renders/status-<variant>-light-gray.png` | `renders/status-<variant>-dark.png`, `renders/status-<variant>-dark-gray.png` | no |
| `exceptions`, `veryMany` | live, screen recording | held ↓ through the list (expansion motion, A25) | `renders/live-heldarrow-exceptions.mov`, `renders/live-heldarrow-veryMany.mov` | — | no |

### Component and library evidence

Not applicable: the artifact selects only platform components (AppKit, SwiftUI); no third-party UI component library is involved. Platform availability facts are frozen above.

## Steelman (`EVAL-16`)

The builder leaves this empty. The reviewer fills it after the structure pass.

```text

```

## Required reviewer output

Write `.considered/menu-bar-popover/REVIEW.json` from the considered skill's `assets/templates/REVIEW.json`, replacing the stale file there without reading it, with `reviewPass` set to `initial`, `reviewScope` set to `render-and-source` when the "Render evidence" section lists captured files (otherwise `specification-only`), and each render you relied on listed in `artifact.previewEvidence` with its kind (snapshot or live) and limitation. Each finding must include ID, severity, rule, description, evidence, exact fix, and effort. End with the gate (combine with `node <skill-dir>/bin/considered.mjs gate <report.json...> --review .considered/menu-bar-popover/REVIEW.json`), weighted score if scorable, ordered fix list, working elements, and scope limitations.
