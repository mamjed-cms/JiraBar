# Structure

**Surface id:** `menu-bar-popover`
**Route:** `structure x operate x existing`
**Frame:** `.considered/menu-bar-popover/FRAME.md`
**Target:** specification-only (`.considered/menu-bar-popover/DESIGN.md` carries the layout, state and copy specification)
**Status:** ready
**Revised:** 2026-12-22 (revision 3; the assigned hand, zones, tiers and contract are unchanged; change record in `DESIGN.md` §15)
**Contract placement:** sidecar (`CONTRACT.md`). No source file is changed in this pass; when the slice is built, the same block goes in a `/* */` comment at the top of the popover root view file.

## Assigned hand

Drawn with `node <skill-dir>/bin/considered.mjs roll --mode operate`. Two hands were drawn in one command, with the assignment fixed before drawing: the first to `menu-bar-popover`, the second to `settings`. This is the first.

| Layer | Assigned id | Name | Law carried into the surface |
| --- | --- | --- | --- |
| Organizing axis | `object-dossier` | Object Dossier | The window is organized around one named issue at a time: its identity, state, why it needs you, and the decisions available on it, as a complete case. Facts not traceable to that issue or the list it came from are removed or linked. |
| Depth strategy | `master-detail-split` | Master Detail Split | The list and the selected issue's detail stay visible together. Choosing a row changes only the detail; list order, scroll position and find text stay put. List actions stay with the list, issue actions with the detail. |
| Framing | `exception-first` | Exception First | The window opens on what needs you (overdue, due, top priority, or a sync problem) before ordinary work. With no exception, it states a scoped, timed all-clear, never a blank. |
| Direction | `bloomberg-terminal-1990s` | Bloomberg Professional 1990s Function Screen | Skeleton only: keyboard-addressable functions (type a key, press Return), synchronized panes (selection drives the detail), tight one-line density with tabular numerals, a persistent status rail and command rail, and change-local animation. The clothes (black field, amber palette, bitmap type, uppercase function names) are not carried: the owner's brief pins native macOS 26 appearance (system materials, Liquid Glass where the system applies it, SF type, semantic colours), and genre conventions own ground, chrome and colour on a daily-operate tool (`MODE-09`). |

**Reproduction key and generation:** `cns-94nz884v/0`
**Roll method:** script
**Rejected reroll history:** none

## Zone map

| Zone | Heading in the user's words | Questions | Elements | Object | Order rationale |
| --- | --- | --- | --- | --- | --- |
| A | What needs me now | Q1, Q2, Q3, Q6, Q7 | E1, E2, E3, E6, E7 | Issue (selected), Snapshot | Exception first: the status item answers before any click; on open, the sync line (only loud when the data is not current) sits above the selected issue, which is the first exception by default |
| B | Everything on my plate | Q4, Q5, Q8, Q9 | E4, E5, E8, E9 | Issue (collection), Find text | Master list below the detail: find field first (it scopes the list), then "Needs you" rows, then stage groups in workflow order, then the capped notice |

Zone headings are structure labels and never render (`HON-06`). The rendered section headers are "Needs you", the stage names Jira returns, and nothing else.

## Hierarchy table

| ID | Element | Answers question | Tier | Devices and points | Position or disclosure | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | Selected-issue detail: reason line, summary (up to 3 lines), stage and status, due, priority, last changed in Jira, key and metadata, "Open in Jira" | Q1 | P0 | position 2 + size 2 + whitespace 1 = 5 | top of the window under the sync line, at a fixed height whatever it holds; default selection is the first "Needs you" row; with none, holds a statement (all-clear variants, empty, unconfigured, unavailable, identity checking, account not confirmed, find no match, still loading, unlisted key) | Beats the list because it answers "which first, and why" and carries the open action in one place; every other element leads to it |
| E2 | Status item value: Jira mark plus the needs-you count, or the mark alone only when it is verified that nothing needs you (owner decisions OD1, OD6); dimmed, "0+" or "!" otherwise (OD6, OD7) | Q2 | P1 | position 2 (menu bar) | always visible in the menu bar | The only element visible when closed; never animates on routine refresh |
| E3 | Sync status line: age of last successful fetch, refresh in progress, or the sync problem and its fix | Q3 | P1 | position 2 + weight 1 only when not current; 0 when fresh | top rail of the window | Quiet caption when fresh; becomes the first exception when stale, offline, rejected or failing |
| E4 | Issue list: "Needs you" section first, then stage groups (to do, in progress, done, other) with counts | Q4 | P1 | size 2 + weight 1 on section headers | below the find field, scrolls | One issue appears once; one-line rows |
| E5 | Find field | Q5 | P1 | enclosure 1 + position 1 | first element of zone B, directly above the list it filters; holds keyboard focus on open | Typing a key and pressing Return opens it, listed or not |
| E6 | Reason labels ("Overdue by 2 days", "Due today", "Due tomorrow", "Due in 2 days", "Highest priority"; short forms on rows) | Q6 | P2 | weight 1 (symbol plus text) | first line of E1; trailing on any row with a reason | Jira facts only; no colour-only meaning |
| E7 | Move control ("Move to…" menu of Jira's transitions) | Q7 | P2 | enclosure 1 (bordered button) | in E1, beside the status it changes; also in each row's context menu | Pessimistic; result shown in place |
| E8 | New or changed marker | Q8 | P2 | weight 1 (symbol on rows, text in E1) | trailing on any list row; in E1's reason line | Passive (owner decision OD4); never notifies, never changes E2 |
| E9 | Capped-list notice ("Showing 10 of 23 …") | Q9 | P3 | 0 | last row of the list, only when capped | Lower-bound honesty |
| C1 | Refresh button | chrome | P4 | 0 | trailing end of the sync rail | Icon with accessible name |
| C2 | Settings button | chrome | P4 | 0 | command rail (footer), leading | ⌘, |
| C3 | More menu (Open search results, Create issue, JiraBar Help, About JiraBar, Quit JiraBar, update notice last when present) | chrome | P4 | 0 | command rail, trailing; ⇧⌘M | Overflow; an AppKit menu so a key press can open it |
| C4 | Update notice ("New version available") | chrome | P4 | 0 | last row of the window, only when a newer release exists | Owner decision: stays last |
| C5 | Secondary-click command menu on the status item | chrome | P4 | 0 | status item, right-click or Control-click | Refresh, Settings…, JiraBar Help, About JiraBar, Quit JiraBar, update notice last |

Encoding check: only E1 exceeds 4 points (`HIER-04a`). Accent colour marks only the "Open in Jira" button and the selected row (`HIER-04b`).

## Action table

| ID | Action | Scope | Tier | Treatment | Risk | Label | Disabled rule | Loading | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Open the selected issue in the default browser | S1 | primary | prominent system button (accent), Return key; double-click on a row | safe | Open in Jira | never disabled; with no selection the button is absent, a statement holds E1, and Return activates the statement's default (prominent) button if it has one | none (hand-off to the browser) | bottom trailing of E1 |
| A2 | Refresh now | S1 | tertiary | borderless icon button `arrow.clockwise`, ⌘R | safe | Refresh now | never disabled; while a refresh runs it shows progress and a second press is ignored | in-place spinner replaces the symbol, same frame | trailing end of the sync rail |
| A3 | Open Settings | S1 | tertiary | borderless icon button `gearshape`, ⌘,; the same action is every state's Settings fix button, labelled "Open Settings", which focuses the field the state names | safe | Open Settings | never | none | command rail, leading; fix buttons in the sync rail or the detail statement |
| A4 | Open search results in Jira | S1 | overflow | menu item | safe | Open search results | enabled; on invalid configuration, explains in the sync line | none | More menu |
| A5 | Create issue in Jira | S1 | overflow | menu item | safe | Create issue | as A4 | none | More menu |
| A6 | About JiraBar | S1 | overflow | menu item | safe | About JiraBar | never | none | More menu |
| A7 | Quit | S1 | overflow | menu item, ⌘Q | reversible | Quit JiraBar | never | none | More menu, last group |
| A8 | Move the selected issue to a status | S3 | secondary | bordered button opening an AppKit menu of Jira's transitions (click, or → from the list or an empty find field); from the keyboard, ↓ highlights a transition and Return commits; nothing is highlighted until then | reversible (Jira-dependent) | Move to status | absent when Jira returns no transitions; the status renders as plain text | row and detail show "Moving to In Review…" (the transition's target status), menu disabled for that issue until Jira answers | in E1, beside the status |
| A9 | Row context menu: open | S4 | overflow | context menu item | safe | Open in Jira | never | none | row context menu |
| A10 | Row context menu: move | S4 | overflow | submenu of transitions; choosing one first selects that row, so its pending state and outcome show in E1 as for A8 | reversible (Jira-dependent) | Move to status | absent with no transitions | as A8 | row context menu |
| A11 | Open JiraBar's help | S1 | overflow | menu item, ⌘? | safe | JiraBar Help | never; opens the README the owner chose (OD10) in the default browser | none | More menu and secondary-click menu, before About |

Friction: a move is externally visible in Jira and its reversal depends on the workflow offering a way back (P15), so it is pessimistic (`ACT-18`): no optimistic success, no in-app undo, and no copy claiming either. The friction is an explicit choice: a pointer picks the transition in the menu; a keyboard user must highlight one with ↓ before Return commits, so → then Return never moves an issue.

## Layout and state plan

**Target viewport or medium:** `NSPopover` anchored to the status item, 380 pt wide, when opened by a click on the status item. When opened by a reopen (Finder or Spotlight), the same content shows in a panel at the top trailing corner of the active screen, so the window stays reachable when the menu bar hides the status item (`DESIGN.md` §2.1). Its height is computed when it opens (content up to `min(620 pt, visible screen height − 80 pt)`) and then stays fixed while it is open; the list scrolls inside it. Detail and sync rail never scroll away. The detail has a fixed height, so selecting, filtering, refreshing or moving never shifts the list or the command rail.
**Reading order and P0 placement:** sync rail (E3) → selected-issue detail (E1) → find field (E5) → list (E4: Needs you, stage groups, capped notice) → command rail → update notice. VoiceOver follows the same order. Keyboard focus starts in the find field and Tab follows this order from there, wrapping (`DESIGN.md` §2.6).
**Default disclosure:** every zone default; only E9 and C4 are conditional. Move choices sit one menu deep.
**Responsive priority behavior:** on short displays the list shrinks first; the detail keeps its fixed height (3 summary lines, then truncation with the full text in the accessibility label and in Jira). At the largest text sizes the reserved detail height is computed from the text size on open and the metadata line drops to a second row; tiers never reorder (`COMP-09`).
**Data regions and freshness budgets:** one region (the snapshot) with one source (the JQL search). Budget per `FRAME.md` A6; it is never rendered.
**Required empty, loading, partial, stale, error, no-permission, and overflow behavior:** full matrix in `DESIGN.md` §3. Summary: cached content renders first; first load without cache shows a skeleton of three rows and keeps the find field usable for issue keys; a failure inside the freshness budget is named quietly in the sync rail, and only past the budget does it escalate and dim the status item; rejected sign-in, rejected query and an account JiraBar cannot confirm escalate at once, with one condition shown at a time in a fixed precedence; unavailable-without-cache replaces the list with the cause and one fix; an unknown signed-in identity lists issues by stage with no "Needs you" while JiraBar retries, then offers a sign-in remedy; capped shows E9 and qualifies the "Needs you" header; a missing transition list hides A8; each class of move failure names its remedy; a moved issue that leaves the list is confirmed in the sync rail; selection never falls to none while rows remain.

## Deleted or deferred

| Item | Deleted or deferred | Why |
| --- | --- | --- |
| Alphabetical status grouping | deleted | Workflow-stage order is the domain order |
| 50-character summary cut with hover-only tooltip | deleted | Hover-only information is banned; E1 shows up to three lines, with the full text in its accessibility label |
| "Transition to..." submenu header item | deleted | The Move control names its own purpose |
| Transition success notification while the window is open | deleted | Result shown in place; still posted if the window has closed |
| Top-level "Open Search results" | moved to overflow | It is the job's failure path; reachable, not promoted |
| Issue description, comments, attachments | deleted | Not fetched; would add a request per issue |
| Copy key or link | deleted | No evidence supports it |
| Change notifications | deferred | Owner dropped the job (E8); X1 |
| Widget, Live Activity | deferred | No job evidence (`JOBS.md` scope ledger) |
| Detached popover panel | deferred | No evidence of a keep-open need; revisit after RQ1 |

## Canonical contract

Identical to `.considered/menu-bar-popover/CONTRACT.md`.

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

## Principles Applied

Filtered from `assets/principles-index.json` to `operate` and `*`.

### Organizing the window
- IA-17 (default view answers the top questions completely): the default render answers Q1 to Q5 with no click beyond opening; Move is the only one-level disclosure.
- IA-08 (glance test): zone A is the three-second read (status item, sync rail, selected issue, its reason); everything slower lives in zone B.
- IA-21 (filter scope visible): the find field is the first element of zone B, attached to the list it filters, never above the detail it does not filter.
- IA-20 (disclosure is not navigation): selecting a row changes the detail in place; opening Jira is the only context change and is named "Open in Jira".
- COMP-14 (no nested overlays): Move is a native menu from the popover, never a second popover; Settings and About open as windows.

### Hierarchy and emphasis
- IA-04 (identity first): rows lead with the summary; the key follows in monospaced digits as the spoken handle.
- IA-05 (state always visible): every row carries its stage symbol; stage-group rows sit under their status-name header, and the detail shows the stage symbol plus the status name. Rows in "Needs you" carry the status name only in their accessibility label, a recorded width trade-off (`DESIGN.md` §2.2, order 4).
- HIER-13 (adjacent tiers separate decisively): E1 summary in `.title3` semibold against list rows in `.body` regular, plus E1's whitespace isolation; section headers in `.subheadline` semibold secondary.
- HIER-04c (no redundant low-tier encoding): reason labels use symbol plus text only, no fill, no border, no colour badge.
- MODE-08 (operate chrome stays quiet): rails and headers stay monochrome; accent appears only on "Open in Jira" and selection.
- MODE-09 and MODE-10 (genre owns ground; the direction still gets one expression): native ground and controls; the dealt direction lands as the keyboard function model ("type a key, press Return") and the one-line, tabular-numeral density.
- DASH-08 (significance threshold): the status item does not animate or change shape on a routine refresh; only a change in the count re-renders it.

### Actions and states
- ACT-12 and ACT-13 (placement by container; order by workflow): "Open in Jira" sits bottom trailing in the detail; Move lists Jira's transitions in the order Jira returns them, never alphabetized.
- ACT-18 (pessimistic for consequential actions): moves wait for Jira; the row shows "Moving to In Review…" and the outcome only after the response.
- HON-04 (outcome copy states what the system did): success reads "Moved to In Review", the status Jira reports after refresh; a moved issue that leaves the list reads "Moved ABC-123. It's no longer in your list."; no "notified", no undo promise.
- STATE-03 (errors are actionable): every failure line names the cause and one fix ("Jira didn't accept your email and API token." with "Open Settings").
- A11Y-07 and A11Y-08 (keyboard complete; announcements): every action has a key path with macOS Keyboard navigation on and off, Tab follows the visual order, and activation returns to the previous app when the window closes; refresh completion, failures and move results post an accessibility announcement.
- DASH-18 (tooltips carry precision only): no information is hover-only; tooltips repeat visible labels or give exact timestamps.

## Structure exit

- [x] Every zone answers ranked questions and has 3 to 7 distinct elements.
- [x] Exactly one P0 and three to five P1 elements are declared.
- [x] P4 chrome is explicitly demoted.
- [x] Every action has scope, tier, risk, and state behavior.
- [x] Contract is valid in its wrapper or sidecar form.
