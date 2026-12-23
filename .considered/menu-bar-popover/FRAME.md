# Frame

**Surface id:** `menu-bar-popover`
**Route:** `frame x operate x existing`
**Delivery:** specification
**Target:** `JiraBar/AppDelegate.swift` (status item and `NSMenu` today); specification-only, no source change
**Status:** ready
**Revised:** 2026-12-22 (revision 4: owner decisions OD-V1 to OD-V3 recorded below, the calmer layout with inline detail; Q5 and Q7 defaults, the container choice, candidate elements and the find object revised; A7 and A11 revised; A24 to A26 added; change record in `DESIGN.md` §15. Final owner decisions OD11 and OD12 recorded below; revision 3: owner decisions OD6 to OD10 recorded below; assumptions A5, A9, A11, A17, A18 revised; A21 to A23 added; change record in `DESIGN.md` §15. Revision 2: OD1 to OD5; A1, A5, A9 revised; A17 to A20 added)

The surface is the status item plus the compact window it opens. It replaces the `NSMenu` built in `AppDelegate.makeMenuItems`. Route `existing`: the current menu is read first and its owner decisions are constraints (listed below), superseded only where this frame says so.

## Job trace

**Record:** `hypothesis`
**Performer:** `J1` (developer, the owner; sole performer)
**Job stage:** Locate (break stage), Confirm (second break), Execute; Conclude for the related job J1-R2
**Outcomes served:** `O1, O2, O3, O4, O5, O6`; `O7` through passive in-window markers only (the changes split, resolved by the owner on 2026-12-22, `JOBS.md` E9)
**jobs-score:** `6/12`
**Inherited assumptions:** `A3`, `A4` from `JOBS.md`; `A1`, `A2` from `PRODUCT.md`
**Anti-needs:** `X1` (noise on routine updates), `X2` (data shown as current when it is not), `X3` (credentials outside Keychain and the configured host)
**Arrival state (hypothesis):** When a task or focus block ends, a ping arrives, or the day starts, the developer is at their Mac with the menu bar visible, another app frontmost, and the status item in view.
**Exit state:** so I can pick up the right work without opening Jira to decide.
**Mode from job record:** use moment, so `operate`. No override.
**Break-stage P0 question:** Locate breaks today (`E2`: what needs attention now is indistinguishable from what is merely open). It drives Q1. Confirm (`E5`) holds a P1 (Q3) on the same view, not behind a drill.

## Brief score

| # | Dimension | 0 | 1 | 2 | Score | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| PS1 | Human named | "users" | a role | a role with expertise level and context of use | 1 | J1, E1, E6 (hypothesis cap) |
| PS2 | Decision named | none | implied | explicit decision with a time budget | 2 | Owner brief: glance question, primary action; E2 names a five-second check |
| PS3 | Consequence named | none | vague | specific cost of being wrong | 2 | J1 `Wrong if:` (opening the browser to decide); X2 |
| PS4 | Frequency named | none | approximate | specific cadence and trigger | 1 | E1 triggers named, cadence unmeasured (hypothesis cap) |
| PS5 | Success measurable | none | subjective | observable behavior change or metric | 1 | O1 to O6 carry measures, elicited only (hypothesis cap) |
| PS6 | Scope bounded | open ended | loosely bounded | explicit in and out of scope | 2 | Handoff: popover and settings ship; About and widgets deferred; `PRODUCT.md` out of scope |
| PS7 | Constraints known | none | some | data, platform, performance, compliance, brand | 2 | `PRODUCT.md` constraints table, `AGENTS.md` |
| PS8 | Current state known | none | anecdotal | existing behavior, workaround, or prior art documented | 1 | `PRODUCT.md` P1 to P15 from source; workaround C1 to C3 elicited (hypothesis cap) |

**Total:** 12 / 16
**Gate:** proceed

## Decision

> The developer decides which open issue to pick up next, or that nothing needs them yet, within a glance of a few seconds, using the issues their query returns with Jira's status, due date, priority and last-change time; being wrong costs a focus-breaking trip to Jira in the browser, or starting the wrong work while a due issue waits.

**Human goal:** complete
**Observable finish:** the developer opens the chosen issue in Jira, or moves it to its next status, or closes the window knowing nothing needs them, without opening Jira's issue search.
**Current workaround or alternative artifact considered:** the current `NSMenu` (alphabetical status groups, no urgency signal, no freshness), the Jira web app, email and Slack notifications.

## Mode and surface choice

**Mode:** operate
**Mode evidence:** use moment (`JOBS.md` surface candidates); the finish is an action on one issue.
**Surface route:** existing
**Why this is one surface:** the status item and its window answer one question at two zoom levels: "does anything need me" (closed) and "which one, and why" (open). Both read the same snapshot.
**Mode collision rejected or split:** "review everything by status at start of day" (`E1`) is the same operate task over the same list, served by the stage groups below the exceptions. Settings, history and About are split into separate windows (owner brief R7).
**Dashboard type:** operational (compact variant: minutes horizon, near-live refresh, act in place; module budget held at the low end because the surface is a menu bar window)

### Container choice (constraint for `structure`)

Apple's menu bar guidance says to show a menu, not a popover, unless the functionality is too complex for a menu. This surface needs a persistent freshness line, a selected issue that expands in place with its own controls, type-to-find with keyboard focus, and in-place transition results. An `NSMenu` cannot hold focus in a text field across rebuilds or put buttons inside an expanded item, so a popover-style window is used. A compact `NSMenu` is kept on secondary click for the short command list (Refresh, Settings, Help, About, Quit, update).

## Job coverage of the current menu (existing route)

| Stage | Outcome | Current menu serves | Where it breaks |
| --- | --- | --- | --- |
| Locate | O1 | Lists issues grouped by status name, alphabetically | No due, priority or change signal is fetched; urgent and ordinary rows look identical |
| Confirm | O3 | Keeps the last good count and rows after a failure (owner decision) | Age is never shown; a failed background refresh is visible only as a notification |
| Execute | O2 | One click opens the issue in the browser | Deciding still needs the browser: summary is cut at 50 characters with the full text only in a hover tooltip |
| Locate | O4 | None beyond scanning | No find; a mentioned key not in the list cannot be opened |
| Monitor | O5 | Error notifications deduplicated; no Dock icon | The count is the total, so it is non-zero almost always and carries no "look now" signal |
| Conclude | O6 | "Transition to..." submenu per row | Works, but discoverable only by hover or arrow keys; success is a notification, not visible in place |
| Monitor | O7 | None | Contested; see below |

## Question inventory

| ID | Tier | Question | Decision it drives | Frequency | Default or disclosed | Outcome |
| --- | --- | --- | --- | --- | --- | --- |
| Q1 | P0 | Which issue needs me first? | pick it up now, or keep scanning | every open | default | O1, O2 |
| Q2 | P1 | Do I need to look right now? | open the window or stay in the current task | every glance at the menu bar | default (status item) | O1, O5 |
| Q3 | P1 | Is this current enough to trust? | act on the list, or refresh or fix sign-in first | every open | default | O3 |
| Q4 | P1 | What else is on my plate, by stage? | choose among ordinary work when nothing is urgent | most opens | default | O2 |
| Q5 | P1 | Where is the issue someone just mentioned? | open it by key or title words | after a ping | default (typing opens find; no click, OD-V2) | O4 |
| Q6 | P2 | Why does it need me? | trust the ranking, or override it | every exception | default (marks on rows; words in the expanded row) | O1 |
| Q7 | P2 | Can I move it on from here? | change status without opening Jira | after finishing work | default (one control in the expanded row) | O6 |
| Q8 | P2 | What changed since I last looked? | re-read a changed issue before picking | some opens | default, passive marker | O7 (contested) |
| Q9 | P3 | Am I seeing everything my query matches? | widen the query or open the rest in Jira | when capped | default when capped, hidden otherwise | O3 |

## Object model

One performer; every changing action touches the Jira issue only through the transitions Jira returns for the requesting user (P15).

| Object | Identity | Ranked attributes | States | Relationships | Actions |
| --- | --- | --- | --- | --- | --- |
| Issue | summary, with key as the spoken handle | needs-you reasons; assigned to the signed-in user or not; status and its stage; due date; priority; last changed in Jira (`updated`); key; type; project; assignee or "Unassigned" | stage: to do, in progress, done, unknown; local: new to the list, changed since last look, moving, moved, move failed | in one project; offers zero or more transitions | open in Jira; move to a status |
| Snapshot | the configured site plus the query, for one signed-in account | last successful fetch time; capped flag and total; issue count; signed-in identity (known, checking, or not confirmed) | unconfigured, first load, fresh, refreshing, failed within budget, stale, offline with cache, unavailable without cache, sign-in rejected, query rejected, identity checking, account not confirmed | holds issues | refresh now; open settings |
| Transition | name | id; target status (`to`, P17) | available, pending, succeeded (still listed, left the list, refresh failed), failed (needs fields, sign-in rejected, conflicting change, not accepted, not found, offline, lost contact) | belongs to an issue | move |
| Find text | the typed text | key-shaped or words | closed, empty, matches, exact key, no match, key not in list | filters the issue list and sets the selection (`DESIGN.md` §2.7.7); opened by typing or ⌘F (OD-V2) | open the key in Jira; clear and close |

## Where the evidence disagrees

| Split | Who sees it | Who may do it | Behaviour or `A#` |
| --- | --- | --- | --- |
| Changes: E2, E4 (missing changes is a struggle; never surprised) versus E8 (owner dropped "notice changes quietly") | J1, inside the open window only | n/a | Pull, never push. A row that entered the list, or whose Jira change time is later than the moment the window last closed, carries a passive marker ("New", "Changed"). Markers never post a notification, never change the status item, never make an issue "need you", and clear when the window closes. Resolved 2026-12-22: the owner chose to ship the markers this way (RQ4, `JOBS.md` E9). |
| Transitions: E2 (status change is tedious) versus E4 (not a done criterion) | J1 | J1, through Jira's permissions | Move stays one control in the expanded row and one entry in each row's context menu. It is never the primary action and never visible on every row. |
| Notifications: E3, E7 (notifications are the alternative that would win) versus E5 (noise) | J1 | n/a | No new notification types. Feedback for a background refresh or a move that finishes while the window is open renders in place; the existing notification is posted only when the window is closed by then. Background offline failures never notify (OD8); a user-clicked Refresh that fails always notifies (OD8, owner commit `708b3ef`). |

## Candidate elements and deletions

| Element | Answers question | Keep, disclose, or delete | Reason |
| --- | --- | --- | --- |
| Selected issue, expanded in place (default: the first issue that needs you) | Q1 | keep (OD-V1) | the focal answer; lets the decision happen without the browser |
| Status item value | Q2 | keep | the glance answer without a click |
| Header anchor ("2 need you", or the state's statement) | Q2 | keep (revision 4) | the in-window verdict, one line, above the list |
| Status line (header) | Q3 | keep | the freshness promise; escalates only when the data is not current |
| Issue list: "Needs you" section first, then status sections by stage | Q4, Q1 | keep | the collection the expanded issue is chosen from |
| Find field, opened by typing or ⌘F | Q5 | keep, disclosed on a keystroke (OD-V2) | the after-a-ping path; also opens an unlisted key |
| Due and priority marks on rows; the reason in words in the expanded row | Q6 | keep | explain the ranking in Jira's own terms |
| Move control | Q7 | keep, one level deep | related job J1-R2 |
| New or changed marker | Q8 | keep, passive (owner decision) | see split above |
| Capped-list notice | Q9 | keep, only when capped | honesty about a lower-bound list |
| Fixed detail panel above the list (revision 3) | Q1 | delete (OD-V1) | the selected row expands in place |
| Issue key on collapsed rows | Q5 | delete (OD-V3) | shown in the expanded row, the accessibility label and find results |
| Reason label on rows | Q6 | delete | the trailing due and the priority mark carry it |
| Sync rail and command rail (revision 3) | Q3, chrome | replace | one header: status line, anchor, gear menu |
| Status-name headers as disabled menu items | Q4 | replace | section headers with counts |
| Alphabetical status order | Q4 | delete | workflow-stage order (to do, in progress, done) is the domain order |
| 50-character summary cut with hover-only tooltip | Q1 | delete | hover-only information is banned; the expanded row shows two lines of the summary, with the full text in its accessibility label |
| "Transition to..." header item | Q7 | delete | the Move control names its own purpose |
| Transition success notification while the window is open | Q7 | delete | shown in place |
| "Open Search results" as a top-level footer item | none | move to overflow | it is the job's failure path, kept reachable but not promoted |
| Create issue, Help, About, Quit, update notice | chrome | keep as P4 | utility; Help is required by brief R6 and opens the destination the owner chose (OD10); update notice stays last (owner decision) |
| Issue description, comments, attachments | none | delete | not fetched; each would add a request per issue |
| Copy key or link | none | delete | no evidence supports it |

## Owner decisions carried as constraints

| Owner decision | Treatment in this surface |
| --- | --- |
| Never blank (old content until new is ready) | kept: the window renders the cached snapshot first and swaps in one step |
| Update notice stays last | kept: last row of the window and last item of the gear menu and the secondary-click menu |
| Restored original "project" icon (and the "hash" icon) | kept in the expanded row's metadata line |
| No repeated notifications (same look) | kept: `NotificationGate` unchanged; no new notification types |
| Failed refresh keeps last good count and content | kept, and the age is now shown |
| "Unassigned" label | kept |
| No Dock icon | kept (`LSUIElement`) |
| Adaptive grey secondary text | kept: `secondaryLabelColor` / `.secondary` |
| Reuse open windows | kept for Settings and About |
| VoiceOver labels | kept and extended to every new element |
| ⌘, for Settings | kept inside the window (gear menu) and in the secondary-click menu |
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

### Owner design decisions, 2026-12-22 (revision 4)

Source: owner design decision, 2026-12-22, `elicited (owner)`. The owner judged the built phase 1 prototype visually cluttered and named Things and a calm calendar menu bar popover as references. These decide the window's layout. They override the dealt depth strategy (`master-detail-split`); the override is recorded in `STRUCTURE.md`, and the hand is not rerolled. The rest of the target anatomy in `DESIGN.md` §2.2 (header, gear menu, row contents, sections) is this specification's response to these decisions, not an owner decision itself.

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-V1 | Things-style layout with inline detail. The fixed top detail panel (D2, D9) is removed; the selected row expands in place. | `DESIGN.md` §2.2, §2.7.9, D11 (supersedes D2 and D9); A11, A25, A26; `STRUCTURE.md` hand override. No Things checkboxes or branding, no opaque cards or custom content backgrounds, no `glassEffect` on content, no dimming behind the expansion, no per-project colours: the system popover glass only. |
| OD-V2 | Type-to-find. There is no find field at rest; typing a letter or ⌘F swaps the header anchor for a find field, and Esc clears it and restores the anchor. Find still matches issue keys and summaries, and the existing selection and Return rules still apply. | `DESIGN.md` §2.6, §2.7.7, §2.7.10, D13; A24. Digits open find too, so the list's type-select never receives a printable key. |
| OD-V3 | The issue key is not on collapsed rows. It shows in the expanded row and in find results. | `DESIGN.md` §2.2, §4.4, §5 A11Y-05 (the row's accessibility label carries the key and the reason) |

Owner decisions, 2026-12-22 (`elicited (owner)`), resolving `DESIGN.md` §8 Q12 and Q13 for the production build:

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q12 | When an update exists, "New version available" is also the last gear menu item, below Quit. | `DESIGN.md` §2.2 order 1, §8 Q12; `PopoverMenus.gear` |
| OD-Q13 | Build the overdue due label in system red, then measure the resolved `systemRed` against the popover background in light and dark with a unit test; under 4.5:1, ship `.primary` semibold text with a small red `calendar.badge.exclamationmark` before it. Measured 2026-12-23 on `windowBackgroundColor` (the snapshot backdrop): light 3.57:1, dark 4.86:1, so the badge form ships. | `DESIGN.md` §2.2 order 5, §5 A11Y-01, §8 Q13; `OverdueDueStyle`, `OverdueContrastTests`, `DueLabel` |

## Assumptions

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A1 | (from `PRODUCT.md`) The query returns the performer's own issues. | Since OD2 the "Needs you" rule checks the assignee itself, so a team query no longer puts a colleague's issue in "Needs you" or the count; it only lists more issues (and makes a capped set likelier). | RQ2 desk check |
| A2 | (from `PRODUCT.md`) `duedate`, `priority`, `updated` and `status.statusCategory` are returned on Cloud and Server when requested. | A missing field silently removes one ranking signal. | Fixture capture per instance type, phase 1 |
| A5 | (revised for OD2; revision 3) An issue needs you when it is assigned to the signed-in user (A17), its stage is not done, and Jira says it is overdue, due within the next 2 days (A18), or at a top priority. "High or Highest, or equivalent" is read as the names "Highest" and "High" (Cloud default scheme) plus "Blocker" and "Critical" (the older Server default scheme's top two), case-insensitive. The other default names ("Medium", "Low", "Lowest", "Major", "Minor", "Trivial") are recognised as not top. Any other name is **unranked**: an unranked issue of yours never enters "Needs you", but it makes the count a lower bound ("N+" or "0+") and the all-clear names it, so a custom scheme never yields a false all-clear (`DESIGN.md` §2.5). | Under-flagging on custom schemes (now disclosed, not silent); over-flagging if "High" is routine for the owner. | RQ3 probe with fixtures; owner answer to `DESIGN.md` §8 Q10 |
| A6 | Freshness budget: data is stale once the last successful fetch is older than twice the refresh interval, and never sooner than 10 minutes. The budget is a design input and never renders as copy. | Too tight reads as alarm (X1); too loose hides staleness (X2). | RQ5 refresh log |
| A7 | (revised, revision 4) Window width 380 pt; height grows with content (the header, the collapsed list, one expansion's height reserved whenever any issue row is listed, the update row) to the smaller of 620 pt or the visible screen height minus 80 pt, then scrolls. | Small notched displays may show fewer rows; a short list shows empty space below its last row until a row expands. | Measure on a 13-inch display at the largest text size |
| A8 | Find filters the cached list only, by key prefix or summary words, and offers "Open KEY in Jira" for any key-shaped text. No server text search in this version. | An issue outside the query is reachable only by exact key. | RQ6 probe |
| A9 | (owner-approved, OD5; revision 3 adds the identity digest) The last good snapshot (issues, fetch time, capped flag, seen baseline, and a SHA-256 digest of the signed-in identity, never the plain identifier) is cached as a file in the app's sandbox container, never containing credentials, and is discarded when the site or query changes, when the account changes, and on sign-out (the credential is removed). | Without it, offline-with-cache and instant first render cannot exist (brief R2, R3); without the digest, every launch without network starts with identity unknown. | Unit tests: cache never contains Keychain values or a plain account id, email or username; each clear trigger deletes the file |
| A10 | Primary click toggles the window; secondary click or Control-click opens the compact command menu. | Users who expect a menu on click get a window. | Owner check in the slice |
| A11 | (revised, revision 4) On open, the first issue in "Needs you" is selected and expanded in place; with none, nothing is selected, no row is expanded and the anchor states the all-clear. This default applies only on open and after find is cleared; when a selected issue leaves the list, selection (and the expansion) moves to a neighbouring row and falls to none only when no rows remain (`DESIGN.md` §2.7.2). | A different default changes the one-click path. | RQ1 probe |
| A12 | Default `maxResults` stays at the owner's stored value; ranking runs only on fetched issues and says so when capped. | A small cap can hide an urgent issue from ranking. | Capped-list notice; RQ3 |
| A17 | (revised, revision 3; OD7) "Assigned to you" is decided without an extra request per refresh once the identity is known. Cloud: `assignee.accountId` equals the `accountId` from `GET /rest/api/3/myself` (P18), fetched at launch before the first search and on a site or credential change. Server/Data Center: `assignee.name` equals the `X-AUSERNAME` header of the same search response (P19), compared case-insensitively; when the header is absent, the configured username (`jiraServerUsername`, P20, A23) is used, and with no configured username `GET /rest/api/2/myself` (P20) is tried. The identity's digest is cached (A9), so a launch without network keeps it. While unknown, the probe re-runs before each refresh; after 3 consecutive refreshes whose search succeeded but whose probe failed, or at once when the Server answers `/myself` with 401 and gives no header, the account counts as not confirmed (`DESIGN.md` §2.5). Documented for Cloud and Data Center; assumed to hold on older Server releases. | A mismatch would hide the user's own issues from "Needs you"; a too-eager escalation would show "!" on a network blip, which is why only probes beside a successful search count. | Fixture capture per instance type, including one older Server release if available, phase 1; unit tests of the retry policy |
| A18 | (owner-confirmed, OD9) "Due within the next 2 days" (OD2) means a due date on or before today + 2 local calendar days: today, tomorrow and the day after, plus overdue. | None beyond the local-day reading (A5). | Confirmed by the owner, 2026-12-22 |
| A19 | Activation can be handed back on close: JiraBar records `NSWorkspace.shared.frontmostApplication` before `NSApp.activate()`, then calls `activate(from:options:)` on that app (macOS 14+, documented as a request the system may refuse), falling back to `NSApp.hide(_:)` ("the next app in line is activated"). Whether macOS honours the request in every case is not documented. | Keyboard users would land in no app after Esc. | Phase 3 keyboard run; phase 6 hardware run |
| A20 | A menu opened from a key press with `NSMenu.popUp(positioning: nil, at:in:)` has no item highlighted until ↓ or ↑. Apple documents positioning, not highlighting. | Return could commit a move with no explicit choice. | Phase 3 keyboard run, Keyboard navigation on and off |
| A21 | Opening JiraBar from Spotlight (⌘Space, "JiraBar", Return) or with `open -a` while it runs delivers the reopen event to `applicationShouldHandleReopen(_:hasVisibleWindows:)`. Apple documents the event for a Finder double-click and the Dock only; JiraBar has no Dock icon. | Without it, the keyboard route to the window (`DESIGN.md` §2.6) does not exist, and the fix-during-build contingency in §15 applies. | Phase 1 (`open -a` against the fixture build), phase 3 keyboard run, phase 6 |
| A22 | `NWPathMonitor` reports a satisfied path when the network returns after sleep or loss, and an unsatisfied path while there is none. A request sent right after the path returns can still fail (DNS not ready, captive portal). | A recovery refresh may fail once; one delayed retry covers it (`DESIGN.md` §2.7.3). | Phase 6: sleep and wake, Wi-Fi off and on, with the window closed |
| A23 | On Server, when the response carries no `X-AUSERNAME`, the configured username (`jiraServerUsername`) equals the assignee's `name` (case-insensitive). | If the person signs in with an email or another login name, "Needs you" misses their issues. | Fixture capture on a Server with basic auth, phase 1 |
| A24 | (revision 4, OD-V2) The window's local key monitor (`NSEvent.addLocalMonitorForEvents(matching:handler:)`, which Apple documents as receiving copies of events "prior to their dispatch", a `nil` return stopping dispatch) sees a typed letter before the list's table view does, so the list's type-select (`NSTableView.allowsTypeSelect`, true by default; SwiftUI exposes no documented way to turn it off) never receives it. Apple also documents that the handler is not called for events consumed by nested tracking loops such as menu tracking, so keys typed in an open menu go to the menu. With an input method that composes text, the first keystroke is taken as its raw character. | A letter that reaches the table jumps the selection instead of opening find. | Phase 1 keyboard run (§7.1 exit check 8), with a Latin layout and with one composing input method |
| A25 | (revision 4, OD-V1) Moving the selection with ↑↓ while the expansion follows it reads as calm, not as jitter, when the newly selected row's top edge is held in place and the expand and collapse share the system default animation. | Held-arrow scanning would make the list lurch; the fallback (expand only on click or Space) costs one key per issue. | Phase 1 screen recording of held ↓ through `exceptions` and `veryMany` (§7.1 exit check 6) |
| A26 | (revision 4) With macOS Keyboard navigation on, Tab reaches the "Move to…" and "Open in Jira" buttons inside the expanded list row. Apple documents no key-view rule for controls inside SwiftUI `List` rows. | Without it, those two buttons are reached by → and Return (in both keyboard modes) and by VoiceOver, but not by Tab. | Phase 1 keyboard run with Keyboard navigation on |

## Blocking facts

None. The owner decided the status item count, the row click, the markers, the "Needs you" rule and the cache (OD1 to OD5), then the status item variants, the identity-unknown treatment, silent background offline failures, the 2-day window and the Help destination (OD6 to OD10), all on 2026-12-22. The final owner decisions of 2026-12-22 then settled dimming while offline inside the budget (OD11) and the top priority names (OD12), and the owner's design decisions settled the layout (OD-V1 to OD-V3). The remaining open questions in `DESIGN.md` §8 (capped-set guidance, Q9; the update notice in the gear menu, Q12; overdue red text that misses contrast, Q13) are nonblocking: each is specified with a recommended answer that the prototype builds meanwhile.

## Frame exit

- [x] The brief is scored, and the total is 8 or above or the acceptance is recorded.
- [x] One decision and one mode are declared.
- [x] Dashboard type is declared, or the surface is not a dashboard.
- [x] Q1 has a decision and a P0 candidate.
- [x] Every kept element has a question tag.
- [x] Mode collision is split or rejected.
- [x] All nonblocking gaps are labeled assumptions.
- [x] No unresolved blocking fact affects the next command.
