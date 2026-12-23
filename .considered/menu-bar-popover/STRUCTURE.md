# Structure

**Surface id:** `menu-bar-popover`
**Route:** `structure x operate x existing`
**Frame:** `.considered/menu-bar-popover/FRAME.md`
**Target:** specification-only (`.considered/menu-bar-popover/DESIGN.md` carries the layout, state and copy specification)
**Status:** ready
**Revised:** 2026-12-22 (revision 4: owner decisions OD-V1 to OD-V3 replace the detail panel with a row that expands in place, put find behind typing, and take the key off collapsed rows; one header replaces the sync rail and the command rail. The hand stays as drawn and the owner override of its depth strategy is recorded below. Zones gain E10, the contract changes; change record in `DESIGN.md` §15. Revision 3: hand, zones, tiers and contract unchanged.)
**Contract placement:** sidecar (`CONTRACT.md`). When the slice is built, the same block goes in a `/* */` comment at the top of the popover root view file.

## Assigned hand

Drawn with `node <skill-dir>/bin/considered.mjs roll --mode operate`. Two hands were drawn in one command, with the assignment fixed before drawing: the first to `menu-bar-popover`, the second to `settings`. This is the first.

| Layer | Assigned id | Name | Law carried into the surface | Owner override (revision 4) |
| --- | --- | --- | --- | --- |
| Organizing axis | `object-dossier` | Object Dossier | The window is organized around one named issue at a time: its identity, state, why it needs you, and the decisions available on it, as a complete case. Facts not traceable to that issue or the list it came from are removed or linked. | none: the expanded row is the complete case |
| Depth strategy | `master-detail-split` | Master Detail Split | The list and the selected issue's detail stay visible together. Choosing a row changes only the detail; list order, scroll position and find text stay put. List actions stay with the list, issue actions with the detail. | **overridden by OD-V1.** The detail is no longer a separate pane: the selected row expands in place by a fixed four lines. What still holds: list order and find text never change on selection, issue actions live with the issue (in its expansion), list actions with the list. What no longer holds: choosing a row changes the list's geometry (rows below the expansion move), so scroll compensation keeps the newly selected row's top edge where it was (`DESIGN.md` §2.7.9). |
| Framing | `exception-first` | Exception First | The window opens on what needs you (overdue, due, top priority, or a sync problem) before ordinary work. With no exception, it states a scoped, timed all-clear, never a blank. | none: the anchor states the verdict and the first exception opens expanded |
| Direction | `bloomberg-terminal-1990s` | Bloomberg Professional 1990s Function Screen | Skeleton only: keyboard-addressable functions (type a key, press Return), synchronized panes, tight one-line density with tabular numerals, a persistent status rail and command rail, and change-local animation. The clothes (black field, amber palette, bitmap type, uppercase function names) are not carried: the owner brief pins native macOS 26 appearance, and genre conventions own ground, chrome and colour on a daily-operate tool (`MODE-09`). | **partly overridden by OD-V1 and OD-V2.** Kept: type a key and press Return, one-line rows with tabular numerals, change-local animation. Removed: synchronized panes, the persistent status rail and the command rail (one quiet header and one gear menu replace them). |

**Reproduction key and generation:** `cns-94nz884v/0`
**Roll method:** script
**Rejected reroll history:** none. The override is an owner decision (OD-V1, `FRAME.md`), not a reroll: the hand is recorded as drawn, and no layer was re-selected.

## Zone map

| Zone | Heading in the user's words | Questions | Elements | Object | Order rationale |
| --- | --- | --- | --- | --- | --- |
| A | What needs me now | Q1, Q2, Q3, Q6, Q7 | E1, E2, E3, E6, E7, E10 | Issue (selected), Snapshot | Exception first: the status item answers before any click; on open, the header's status line (loud only when the data is not current) sits above the anchor, which states the verdict; directly below, the first "Needs you" row opens expanded (E1) |
| B | Everything on my plate | Q4, Q5, Q8, Q9 | E4, E5, E8, E9 | Issue (collection), Find text | The rest of the list under the expanded row: the other "Needs you" rows, then status sections in stage order (done-stage sections collapsed), then the capped notice; find replaces the anchor directly above the list it filters |

Zone headings are structure labels and never render (`HON-06`). The rendered section titles are "Needs you", the status names Jira returns, and nothing else. Zones are structural, not screen regions: E1 is drawn as the expanded first row of E4's "Needs you" section.

## Hierarchy table

| ID | Element | Answers question | Tier | Devices and points | Position or disclosure | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | Selected issue, expanded in place: the row line (summary up to 2 lines, semibold, in the system selection), then four fixed lines: status and "Move to…"; due and priority in words; "Changed in Jira …"; key, assignee, type and project with "Open in Jira" | Q1 | P0 | position 1 + weight 1 + whitespace 1 + enclosure 1 (system selection) + accent 1 (selection and the one prominent button) = 5 | the first "Needs you" row under the anchor, pre-expanded on open; ↑↓ move the selection and the expansion together; with no issue selected nothing is expanded and the anchor carries the statement | Beats the list because it answers "which first, and why" and carries the open action in one place; every other element leads to it |
| E2 | Status item value: Jira mark plus the needs-you count, or the mark alone only when it is verified that nothing needs you (owner decisions OD1, OD6); dimmed, "0+" or "!" otherwise (OD6, OD7) | Q2 | P1 | position 2 (menu bar) | always visible in the menu bar | The only element visible when closed; never animates on routine refresh |
| E3 | Status line (header, first line): age of the last successful fetch, refresh in progress, or the sync problem and its fix | Q3 | P1 | position 2 + weight 1 only when not current; 0 when fresh | first line of the fixed header | `.footnote` `.secondary` when fresh; becomes the attention line (symbol, primary semibold text, C1 button) when stale, past the budget, rejected or unconfirmed |
| E4 | Issue list: "Needs you" first, then one section per Jira status in stage order, each titled in bold with a faint count; done-stage sections collapsed on open | Q4 | P1 | weight 1 on section titles + whitespace 1 above each | below the header, scrolls | One issue appears once; one-line rows with no separators |
| E5 | Find field | Q5 | P1 | position 2 + enclosure 1, only while open | absent at rest; typing a letter or digit, or ⌘F, puts it in the anchor's place, directly above the list it filters (OD-V2); Esc clears it and restores the anchor | Typing a key and pressing Return opens it, listed or not |
| E6 | Due and priority marks: the trailing due on rows ("Today", "Mon", "2d late"; red only when overdue, on an unselected "Needs you" row), the priority mark (`chevron.up.2`) on top-priority rows; the reason in words on E1's second line and in the row's accessibility label | Q6 | P2 | colour 1 (red, overdue only) or 0 | trailing on rows with a due date; leading the summary text on top-priority rows; E1 line 2 | Jira facts only; red always beside its text |
| E7 | Move control ("Move to…" menu of Jira's transitions) | Q7 | P2 | enclosure 1 (bordered button) | E1 line 1, beside the status it changes; also in each row's context menu | Pessimistic; result shown in place |
| E8 | New or changed marker | Q8 | P2 | 0 (a small dot) | leading gutter of any row; the word "New" or "Changed" at the end of E1 line 1 | Passive (OD4); never notifies, never changes E2 |
| E9 | Capped-list notice ("Showing 10 of 23 …") | Q9 | P3 | 0 | last row of the list, only when capped | Lower-bound honesty |
| E10 | Header anchor: "2 need you", "At least 2 need you", the all-clear statements, or the state's statement headline; a statement's body and buttons sit at the top of the list region | Q2 | P1 | position 2 + size 2 = 4 | second line of the fixed header, under the status line | The in-window verdict; past tense when the data is past its budget; replaced by E5 while find is open |
| C1 | Attention-line button ("Refresh", or the state's fix button "Open Settings") and refresh progress | chrome | P4 | 0 | trailing end of the status line, before the gear; only in attention states and while refreshing | Absent when the data is current: ⌘R and the gear menu refresh |
| C2 | (retired in revision 4) Settings button | chrome | — | — | merged into C3 as "Settings…" (⌘, unchanged) | id kept, not reused |
| C3 | Settings and more menu: gear button opening Refresh, Settings…, Find, Open search results, Create issue, JiraBar Help, About JiraBar, Quit JiraBar, and the update notice last when present | chrome | P4 | 0 | top trailing of the header; ⇧⌘M | One AppKit menu, so a key press can open it |
| C4 | Update notice ("New version available") | chrome | P4 | 0 | last row of the window, only when a newer release exists | Owner decision: stays last |
| C5 | Secondary-click command menu on the status item | chrome | P4 | 0 | status item, right-click or Control-click | Refresh, Settings…, JiraBar Help, About JiraBar, Quit JiraBar, update notice last |

Encoding check: only E1 exceeds 4 points (`HIER-04a`); the anchor (E10) is the largest type but carries 4. Accent colour marks only the "Open in Jira" button and the selected row (`HIER-04b`); red marks only overdue due text on unselected "Needs you" rows.

## Action table

| ID | Action | Scope | Tier | Treatment | Risk | Label | Disabled rule | Loading | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Open the selected issue in the default browser | S1 | primary | prominent system button (accent), Return key; double-click on a row | safe | Open in Jira | never disabled; with no selection there is no expansion, so the button is absent, and Return activates the statement's default (prominent) button if it has one | none (hand-off to the browser) | bottom trailing of E1 |
| A2 | Refresh now | S1 | tertiary | gear menu item and ⌘R always; a labelled "Refresh" button (C1) in the attention line when the data is stale or past its budget | safe | Refresh now (menu: Refresh) | never disabled; while a refresh runs C1's slot shows progress and a second press is ignored | in-place progress in C1's slot | C1; C3 menu |
| A3 | Open Settings | S1 | tertiary | gear menu item "Settings…", ⌘,; the same action is every state's fix button, labelled "Open Settings", which focuses the field the state names | safe | Open Settings | never | none | C3 menu; fix buttons in the attention line or the statement block |
| A12 | Find | S1 | overflow | gear menu item, ⌘F; typing a letter or digit also opens it, seeded with that character | safe | Find | unavailable (menu item disabled, typing does nothing) only in the no-list states: unconfigured, empty query, unavailable without cache | none | C3 menu |
| A4 | Open search results in Jira | S1 | overflow | menu item | safe | Open search results | enabled; on invalid configuration, explains in the status line | none | C3 menu; E9 link |
| A5 | Create issue in Jira | S1 | overflow | menu item | safe | Create issue | as A4 | none | C3 menu |
| A11 | Open JiraBar's help | S1 | overflow | menu item, ⌘? | safe | JiraBar Help | never; opens the README the owner chose (OD10) in the default browser | none | C3 menu and secondary-click menu, before About |
| A6 | About JiraBar | S1 | overflow | menu item | safe | About JiraBar | never | none | C3 menu |
| A7 | Quit | S1 | overflow | menu item, ⌘Q | reversible | Quit JiraBar | never | none | C3 menu, last group |
| A8 | Move the selected issue to a status | S3 | secondary | bordered button opening an AppKit menu of Jira's transitions (click, or → from the list or an empty find field); from the keyboard, ↓ highlights a transition and Return commits; nothing is highlighted until then | reversible (Jira-dependent) | Move to status | absent when Jira returns no transitions; the status renders as plain text | E1 line 1 shows "Moving to In Review…" (the transition's target status), menu disabled for that issue until Jira answers | E1 line 1, beside the status |
| A9 | Row context menu: open | S4 | overflow | context menu item | safe | Open in Jira | never | none | row context menu |
| A10 | Row context menu: move | S4 | overflow | submenu of transitions; choosing one first selects that row (which expands it), so its pending state and outcome show in E1 as for A8 | reversible (Jira-dependent) | Move to status | absent with no transitions | as A8 | row context menu |

Ids are stable: A12 is new in revision 4 and sits with the menu items it is listed among.

Friction: a move is externally visible in Jira and its reversal depends on the workflow offering a way back (P15), so it is pessimistic (`ACT-18`): no optimistic success, no in-app undo, and no copy claiming either. A pointer picks the transition in the menu; a keyboard user must highlight one with ↓ before Return commits, so → then Return never moves an issue.

## Layout and state plan

**Target viewport or medium:** `NSPopover` anchored to the status item, 380 pt wide, when opened by a click on the status item. When opened by a reopen (Finder or Spotlight), the same content shows in a panel at the top trailing corner of the active screen (`DESIGN.md` §2.1). Its height is computed when it opens (header, the collapsed list, one expansion's height reserved whenever any issue row is listed, and the update row, up to `min(620 pt, visible screen height − 80 pt)`) and then stays fixed while it is open; the list scrolls inside it. The header (status line, anchor or find field, gear) never scrolls. Selecting, expanding, filtering, refreshing or moving never resizes the window.
**Reading order and P0 placement:** status line (E3) with C1 → gear (C3) → anchor (E10) or find field (E5) → statement block (when the state has one) → list (E4: "Needs you" with E1 expanded first, status sections in stage order, done-stage sections collapsed, capped notice E9) → update notice (C4). VoiceOver follows the same order. Keyboard focus starts in the list, on the pre-expanded row (or on the list with nothing selected); Tab follows this order and wraps (`DESIGN.md` §2.6).
**Default disclosure:** one row expanded (the first "Needs you" row; none when nothing needs you); done-stage sections collapsed; find closed. Conditional: E9, C1, C4, the statement block. Move choices sit one menu deep.
**Responsive priority behavior:** on short displays the list shrinks first; the header keeps its lines. The expansion's added lines are fixed at four; the expanded summary shows at most 2 lines with the full text in the accessibility label and in Jira; collapsed rows truncate the summary at the tail. At the largest text sizes the reserved expansion height is computed from the text size on open; tiers never reorder (`COMP-09`).
**Data regions and freshness budgets:** one region (the snapshot) with one source (the JQL search). Budget per `FRAME.md` A6; it is never rendered.
**Required empty, loading, partial, stale, error, no-permission, and overflow behavior:** full matrix in `DESIGN.md` §3. Summary: cached content renders first; first load without cache shows a placeholder anchor and three placeholder rows, and typing still opens find for issue keys; a failure inside the freshness budget is named quietly in the status line, and only past the budget does it escalate, dim the status item and turn the anchor to the past tense; rejected sign-in, rejected query and an account JiraBar cannot confirm escalate at once, with one condition shown at a time in a fixed precedence; unavailable-without-cache replaces the list with the cause and one fix; an unknown signed-in identity lists issues by stage with no "Needs you" while JiraBar retries, then offers a sign-in remedy; capped puts "At least" in the anchor, "first {n} shown" in the status line and E9 last; a missing transition list hides A8; each class of move failure names its remedy inside E1; a moved issue that leaves the list is confirmed in the status line; selection never falls to none while rows remain; a collapsed section expands when the selection enters it.

## Deleted or deferred

| Item | Deleted or deferred | Why |
| --- | --- | --- |
| Alphabetical status grouping | deleted | Workflow-stage order is the domain order |
| 50-character summary cut with hover-only tooltip | deleted | Hover-only information is banned; E1 shows two summary lines, with the full text in its accessibility label |
| "Transition to..." submenu header item | deleted | The Move control names its own purpose |
| Transition success notification while the window is open | deleted | Result shown in place; still posted if the window has closed |
| Top-level "Open Search results" | moved to overflow | It is the job's failure path; reachable, not promoted |
| Issue description, comments, attachments | deleted | Not fetched; would add a request per issue |
| Copy key or link | deleted | No evidence supports it |
| Fixed-height detail panel above the list (revision 3 E1) | deleted (revision 4) | Owner decision OD-V1: the selected row expands in place |
| Find field always present (revision 3 E5) | deleted (revision 4) | OD-V2: typing or ⌘F opens it in the anchor's place |
| Issue key on collapsed rows | deleted (revision 4) | OD-V3: in the expanded row, the row's accessibility label and find results |
| Reason label on rows | deleted (revision 4) | The trailing due and the priority mark carry it; the words are in E1 and the accessibility label |
| Sync rail and command rail (revision 3 E3 rail, C1 icon, C2, C3 placement) | deleted (revision 4) | One header (status line, anchor, gear) replaces both |
| Capped qualifier on the "Needs you" header | deleted (revision 4) | The anchor says "At least", the status line "first {n} shown", and E9 explains |
| Stage symbol on section headers | deleted (revision 4) | Rows carry it; headers are bold titles with a faint count |
| Change notifications | deferred | Owner dropped the job (E8); X1 |
| Widget, Live Activity | deferred | No job evidence (`JOBS.md` scope ledger) |
| Detached popover panel | deferred | No evidence of a keep-open need; revisit after RQ1 |

## Canonical contract

Identical to `.considered/menu-bar-popover/CONTRACT.md`.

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

## Principles Applied

Filtered from `assets/principles-index.json` to `operate` and `*`.

### Organizing the window
- IA-17 (default view answers the top questions completely): the default render answers Q1 to Q4 with no click beyond opening, and Q5 by typing, with no click; Move is the only one-level disclosure.
- IA-08 (glance test): zone A is the three-second read (status item, status line, anchor, the expanded first row); everything slower lives in the rest of the list.
- IA-21 (filter scope visible): the find field takes the anchor's place directly above the list it filters; the status line above it is not filtered.
- IA-20 (disclosure is not navigation): selecting a row expands it in place; opening Jira is the only context change and is named "Open in Jira".
- COMP-14 (no nested overlays): Move and the gear menu are native menus from the popover, never a second popover; Settings and About open as windows.

### Hierarchy and emphasis
- IA-04 (identity first): rows lead with the summary, which gets the width the key and reason gave up; the key, the spoken handle, is in the expanded row, the row's accessibility label and find results (OD-V3).
- IA-05 (state always visible): every row carries its stage symbol; status-section rows sit under their status title, and the expanded row shows the status name. Collapsed rows in "Needs you" carry the status name only in their accessibility label, a recorded width trade-off (`DESIGN.md` §2.2).
- HIER-13 (adjacent tiers separate decisively): the anchor in `.title2` semibold against section titles in `.body` semibold and rows in `.body` regular; the expanded row is set apart by the system selection, its semibold summary and its indented lines.
- HIER-04c (no redundant low-tier encoding): due and priority marks carry no fill, border or badge; the one colour is red on overdue due text.
- MODE-08 (operate chrome stays quiet): the header is monochrome; accent appears only on "Open in Jira" and the selection.
- MODE-09 and MODE-10 (genre owns ground; the direction still gets one expression): native ground, controls and system popover glass; the dealt direction lands as the keyboard function model ("type a key, press Return") and the one-line, tabular-numeral density. Its rails are removed by owner decision.
- DASH-08 (significance threshold): the status item does not animate or change shape on a routine refresh; only a change in the count re-renders it.

### Actions and states
- ACT-12 and ACT-13 (placement by container; order by workflow): "Open in Jira" sits bottom trailing in the expanded row; Move lists Jira's transitions in the order Jira returns them, never alphabetized; the gear menu orders Refresh, Settings, Find, then Jira links, then Help and About, then Quit.
- ACT-18 (pessimistic for consequential actions): moves wait for Jira; the expanded row shows "Moving to In Review…" and the outcome only after the response.
- HON-04 (outcome copy states what the system did): success reads "Moved to In Review", the status Jira reports after refresh; a moved issue that leaves the list reads "Moved ABC-123. It's no longer in your list."; no "notified", no undo promise.
- STATE-03 (errors are actionable): every failure line names the cause and one fix ("Jira didn't accept your email and API token." with "Open Settings").
- A11Y-07 and A11Y-08 (keyboard complete; announcements): every action has a key path with macOS Keyboard navigation on and off, Tab follows the visual order, typed letters open find before the list's type-select sees them, and activation returns to the previous app when the window closes; refresh completion, failures and move results post an accessibility announcement.
- DASH-18 (tooltips carry precision only): no information is hover-only; tooltips repeat visible labels or give exact timestamps.

## Structure exit

- [x] Every zone answers ranked questions and has 3 to 7 distinct elements.
- [x] Exactly one P0 and three to five P1 elements are declared.
- [x] P4 chrome is explicitly demoted.
- [x] Every action has scope, tier, risk, and state behavior.
- [x] Contract is valid in its wrapper or sidecar form.
