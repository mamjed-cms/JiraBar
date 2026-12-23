# Design: status item and issue window

**Surface id:** `menu-bar-popover`
**Status:** draft (specification only), revision 4
**Review status:** stale. No review grades revision 4. The review of revision 2 (2026-12-22, REVISE 88/140; kept as `REVIEW.r2.json`, and the current `REVIEW.json`, both marked stale) graded neither revision 3 nor this one; nor does the review of revision 1 (`REVIEW.r1.json`, REDESIGN 93/140, stale). `REVIEW-PACKET.md` is re-frozen for a rendered fresh review from the snapshot-mode renders of the rebuilt prototype (§7.1); that review writes `REVIEW.json`.
**Updated:** 2026-12-22 (revision 4: owner design decisions OD-V1 to OD-V3, a calmer layout with the selected row expanding in place, type-to-find and no key on collapsed rows; one header replaces the sync rail and the command rail; the §7.1 brief rewritten for the rebuild and snapshot mode. Revision 3: review fixes F1 to F21, OD6 to OD10, the phase 1 brief. Change record in §15)
**Supersedes:** revision 3 of this file and the phase 1 prototype built from it; the `NSMenu` built in `AppDelegate.makeMenuItems` (feature/modernize at `708b3ef`)
**Chain:** `.considered/PRODUCT.md` → `.considered/JOBS.md` (hypothesis, 6/12) → `FRAME.md` → `STRUCTURE.md` → `CONTRACT.md` (sidecar) → this file
**Hand:** `object-dossier`, `master-detail-split`, `exception-first`, `bloomberg-terminal-1990s`, `cns-94nz884v/0` (skeleton only; native appearance pinned by the owner brief). The depth strategy and part of the direction are overridden by owner decision OD-V1 (`STRUCTURE.md`); the hand is not rerolled.

Facts versus assumptions: behaviour marked with a `P#` or `R#` id traces to `PRODUCT.md`. Behaviour marked `A#` is a design assumption from `FRAME.md`. Behaviour marked `OD#` or `OD-V#` is an owner decision of 2026-12-22 (`FRAME.md`, `elicited (owner)`; OD1 to OD12, OD-V1 to OD-V3). `OD-Q7` is the settings surface's owner decision that an empty query runs "My open issues" (`PRODUCT.md` constraints). Review finding ids `F#` in revision 3 refer to the review of revision 2 (`REVIEW.r2.json`). Nothing here traces to the job record as a fact (`JOB-12`); the record only orders what is shown. Sample values (keys, summaries, counts, names, site names) are illustrative instances of the Jira schema, not product claims.

---

## 1. Design contract (owner brief fields)

| Field | Contract |
| --- | --- |
| Primary situation | Coming out of a task or focus block; also after a ping and at start of day (hypothesis, `JOBS.md` E1). The Mac is in use, another app is frontmost, the menu bar is visible. |
| Glance question (smallest surface, no click) | "Does anything need me right now?" answered by the status item: the Jira mark plus the number of your issues that need you (§2.5), and the mark alone only when it is verified that nothing needs you (OD1, OD6). When that number cannot be trusted or JiraBar needs action, the status item changes as §2.5a specifies: dim, "0+" or "!" (OD6, OD7). |
| Window question | "Which issue needs me first, and why?" answered by the header anchor ("2 need you") and, directly below it, the first issue that needs you, already selected and expanded in place (OD-V1). |
| Primary action | **Open in Jira**: opens the selected issue's Jira page (P6). Return key, double-click on a row, or the prominent button in the expanded row; a single click only selects, which expands the row (OD3, OD-V1). With nothing selected, no row is expanded, the button is absent and the anchor holds a statement; Return then activates the statement's default (prominent) button, if it has one. |
| Detail destination | `<site>/browse/<KEY>` in the default browser (P6). The window closes and the browser takes activation; the snapshot, cache and selection rules are untouched, so reopening shows the same list re-anchored on the first exception (A11). An unlisted key typed in the find field opens the same destination without a request. |
| Freshness promise | Source: one Jira search per refresh (P1). Two times are kept apart (R1): **last successful fetch** (local clock, shown in the header's status line as "Updated 2 min ago") and **last changed in Jira** per issue (`updated`, shown in the expanded row as "Changed in Jira 3 h ago"). Maximum age before misleading: twice the refresh interval, never under 10 minutes (A6; never rendered as a number or promise). Inside it, a failed refresh is named quietly ("Offline · updated 3 min ago") and the status item is unchanged. Past it the status line switches to "Last updated 25 min ago" (or the failure's cause) with a symbol and a labelled Refresh button, the anchor turns to the past tense ("2 needed you when last updated"), and the status item dims (§2.5a, OD6). The window never says "up to date" or "all caught up". |
| Platform scope | Ships: status item and issue window, macOS 26.0+, any display that shows the menu bar, light and dark, any accent colour. Settings window ships as its own surface (`.considered/settings/DESIGN.md`). Deferred: widget, notifications for changes, global hotkey, a detached keep-open panel (the reopen panel of §2.1 closes like the popover and is not that), About redesign (About opens the existing window unchanged). Not applicable: Live Activities (no menu bar equivalent; no bounded event in the job). |
| State inventory | preview (fixture launch, snapshot render), unconfigured, loading (first, no cache), fresh with exceptions, fresh all-clear, unranked priority, capped with none needing you, empty query, refreshing with cache, failed within budget (offline, unreachable, server error, unreadable), stale, failed past budget, unavailable without cache, sign-in rejected, query rejected, invalid site, identity checking, account not confirmed, capped, find closed and open (by typing or ⌘F), find match, find no match, unlisted key, done-stage sections collapsed and expanded, move pending, move succeeded (still listed, left the list, refresh failed), move failed (needs fields, sign-in rejected, conflicting change, not accepted, not found, offline, lost contact), issue gone between refreshes, opened as a panel (reopen), long strings, very many, null fields. Matrix and precedence in §3. |

---

## 2. Layout specification

### 2.1 Containers

| Piece | Specification |
| --- | --- |
| Status item | `NSStatusItem` (variable length) as today. Button image: template `mark-gradient-white-jira`, 18 × 18 pt (unchanged). Title: attributed string in `NSFont.monospacedDigitSystemFont(ofSize:weight:)` at the menu bar font size, so "9" to "10" does not shift neighbours. No `statusItem.menu`; the button sends its action on left and right mouse up. Content per §2.5a. |
| Primary click | toggles the issue window: `NSPopover`, `behavior = .transient`, `animates = true`, `contentViewController = NSHostingController(rootView: PopoverRootView(…))` with `sizingOptions = [.preferredContentSize]`. Before showing it, record `NSWorkspace.shared.frontmostApplication` as the previous app, then call `NSApp.activate()` so the window receives keystrokes (list focus, type-to-find), then `show(relativeTo: button.bounds, of: button, preferredEdge: .minY)`. |
| Close and activation hand-back | The window (popover or reopen panel) closes on Esc (find closed), a second status item click, a click outside (`.transient`; for the panel, `windowDidResignKey(_:)`), a browser route (Open in Jira, Open search results, Create issue, JiraBar Help) or a window route (Settings, About). In `popoverDidClose(_:)`: after a browser or window route, do nothing; the browser or the JiraBar window takes activation. Otherwise, if JiraBar is still the active app, call `previousApp.activate(from: NSRunningApplication.current, options: [])` (macOS 14+; Apple documents it as a request the system may refuse). If no previous app was recorded, it has quit, or the call returns false, call `NSApp.hide(nil)` (Apple: "Hides all the receiver's windows, and the next app in line is activated"), but only when no Settings or About window is open. A click outside on another app needs no hand-back: that app activates itself (A19). |
| Secondary click or Control-click | compact `NSMenu`: Refresh (⌘R) · Settings… (⌘,) · separator · JiraBar Help (⌘?) · About JiraBar · Quit JiraBar (⌘Q) · New version available (last, only when present). Each item's `keyEquivalent` is set, so the menu shows the keys the window uses. This keeps Apple's "menu bar extra shows a menu" guidance for the short command list (owner brief: "MenuBarExtra menu for short command lists"). |
| Material | The system popover background, which adopts Liquid Glass on macOS 26 automatically (Apple: "standard components like bars, sheets, popovers, and controls automatically adopt this material"). No custom background, no `glassEffect(_:in:)` on rows, the expanded row or sections (Apple: "Don't use Liquid Glass in the content layer"). No glass button styles inside the popover (glass on glass). No opaque or white cards, no custom row, section or expansion backgrounds, no dimming of the other rows behind the expansion, no per-project colours (OD-V1). The header is a `safeAreaBar(edge: .top)` on the list (macOS 26: it "extends the edge effect of any scroll views affected by the inset safe area"), so rows scrolling under it soften under the system scroll edge effect; no divider line. Reduce Transparency and Increase Contrast are handled by the system popover. |
| Size | 380 pt wide. The height is computed when the window opens (A7): header, the list with every row collapsed and done-stage sections collapsed, plus one expansion's height (§2.2, order 5) reserved whenever any issue row is listed, plus the update row when shown, up to `min(620 pt, visible screen height − 80 pt)`. It then stays fixed while the window is open: selection and expansion changes, find, refreshes, Done disclosure and move results never resize it; the list area keeps its height and scrolls, or shows empty space below its last row. The height is recomputed only on open, or when the window switches between showing issues and a no-list state (unconfigured, empty query, unavailable without cache), and that change animates with the popover (Apple: provide a smooth transition when changing the size of a popover). |
| Re-open from Finder or Spotlight | `applicationShouldHandleReopen(_:hasVisibleWindows:)` always shows the issue window as a **reopen panel** and returns `false`; it never anchors to the status item and never checks whether the item is visible. Why: Apple documents that `NSStatusItem.isVisible` "returns true even if the status item is temporarily hidden due to insufficient space in the menu bar", that `NSPopover.show(relativeTo:of:preferredEdge:)` "does nothing" when the positioning view is not visible, and that `isShown` is true from the moment `show` is invoked, so no documented check tells a hidden item from a shown one. A click on the status item proves it is on screen, so only that route anchors the popover. Apple: "Avoid relying on the presence of menu bar extras." This is also the keyboard route to the window (§2.6), assuming Spotlight sends the reopen event (A21). |
| Reopen panel | `NSPanel` with `styleMask [.titled, .closable, .fullSizeContentView]`, `titlebarAppearsTransparent = true`, `titleVisibility = .hidden`, standard window buttons hidden, title "JiraBar" (read by VoiceOver), `isFloatingPanel = false` (it takes keyboard focus), `hidesOnDeactivate = true` (the `NSPanel` default). Content: the same `NSHostingController(rootView: PopoverRootView(…))`, on an `NSVisualEffectView` with material `.popover` ("the material for the background of popover windows"). Position: top trailing corner of `NSScreen.main.visibleFrame` (the screen "containing the window with the keyboard focus"; `visibleFrame` excludes the menu bar, Dock and camera housing), inset 8 pt from the top and trailing edges. Size, content, keyboard map, close routes and activation hand-back are those of the popover. Opening it while the popover is shown closes the popover first; a status item click while the panel is shown closes the panel and opens the popover. |

### 2.2 Zones, tiers and reading order (top to bottom)

At rest (fixture `exceptions`):

```
┌──────────────────────────── 380 pt ────────────────────────────┐
│ E3  Updated 2 min ago                                    [⚙] C3 │  header, fixed (safeAreaBar, top)
│ E10 2 need you                                                  │  P1 anchor, .title2 semibold
│                                                                 │
│ E4  Needs you  2                                                │  title .body semibold, count .secondary
│ E8 •◐ ⌃⌃ Fix login redirect loop after SSO timeout     1d late  │  E1 row line: system selection
│         In Progress  [Move to… ▾] E7                   Changed  │  E1 line 1 (status, Move, marker word)
│         Overdue by 1 day · Highest priority                     │  E1 line 2 (E6 in words)
│         Changed in Jira 3 h ago                                 │  E1 line 3
│         # ABC-123 · Avery Quinn · Bug · Web  [ Open in Jira ] A1 │  E1 line 4
│     ○ Rotate staging certificates                       Today  │  E6 trailing due
│                                                                 │
│     In Progress  3                                              │
│     ◐ Migrate settings to grouped form                    Thu  │
│     ◐ ⌃⌃ Fix flaky checkout test                       2d late  │  colleague's: no red outside Needs you
│     To Do  5                                                    │
│     ○ …                                                         │
│     › Done  4                                                   │  done stage: collapsed on open
│ E9  Showing 10 of 23 issues. … Open search results              │  P3, capped only
├─────────────────────────────────────────────────────────────────┤
│ C4  New version available                                       │  P4, last, conditional
└─────────────────────────────────────────────────────────────────┘
```

Find open (typing "abc" put the field in the anchor's place; fixture `findMatch` shows the same shape):

```
│ E3  Updated 2 min ago                                    [⚙] C3 │
│ E5  [ 🔍 abc                                              ⓧ ]   │  replaces E10, same height
│     Needs you  1                                                │
│     ◐ ⌃⌃ Fix login redirect loop after SSO timeout     ABC-123  │  find rows: the key trails (OD-V3)
│          …the selected match expands as above                   │
│     In Progress  2                                              │
│     ◐ Migrate settings to grouped form                 ABC-131  │
```

(Section titles are Jira's status names as Jira returns them, plus "Needs you"; JiraBar does not re-case Jira's names. "Avery Quinn" is the fixtures' signed-in user. `•` is the marker dot, `⌃⌃` the `chevron.up.2` priority mark, `›` the system disclosure indicator. Sample dates assume today is Tuesday 22 December 2026, the fixtures' fixed `now` (§7.1). E9 is drawn for position only; when it shows, the anchor reads "At least 2 need you" (§4.3).)

| Order | Element | Tier | Spec |
| --- | --- | --- | --- |
| 1 | Header: E3 status line, C1, C3 gear | P1 (E3), P4 (C1, C3) | The header is a `safeAreaBar(edge: .top)` over the list; it never scrolls and carries no background or divider of its own. Inset 12 pt on each side, 12 pt above the status line, 4 pt between the status line and the anchor, 12 pt below the anchor. **E3 status line**: `.footnote`, `.secondary`, `.monospacedDigit()`, one line when quiet. Attention variant (stale, failed past budget, action needed, §3 precedence 1 to 4): leading SF Symbol (§2.3), text `.primary` semibold, wrapping to at most 3 lines (query rejected carries Jira's message), and C1 at its trailing end. **C1**: a text button, `.bordered`, `.controlSize(.small)`: "Refresh" (stale, failed past budget, move refresh failed) or the state's fix button ("Open Settings"); while a refresh runs, a small `ProgressView` takes C1's slot. At rest (fresh, or failed within the budget) C1 is absent: ⌘R and the gear menu refresh. **C3 gear**: borderless icon button `gearshape`, 24 × 24 pt hit area, top trailing, vertically centred on the status line's first line; accessibility label "Settings and more", help tag "Settings and more (⇧⌘M)". A click or ⇧⌘M builds an AppKit `NSMenu` and shows it below the button with `popUp(positioning: nil, at:in:)`: Refresh (⌘R) · Settings… (⌘,) · Find (⌘F) · divider · Open search results · Create issue · divider · JiraBar Help (⌘?) · About JiraBar · divider · Quit JiraBar (⌘Q) · New version available (last, only when present; §8 Q12). Find is disabled in the no-list states. Shows one sync condition at a time (§3 precedence) and the transient move outcomes of §3. |
| 2 | E10 anchor, or E5 find field | P1 | **E10**: one statement in `.title2` semibold `.primary`, the largest type in the window: "2 need you", "At least 2 need you", "Nothing needs you", or the state's statement headline (§4.3); past tense when the data is past its budget. One line; a statement headline may wrap to 2 lines (the header height then changes with the state, never with the selection). Its body and buttons, when the state has them, render as the **statement block** at the top of the list region (order 4). While loading without cache it is a redacted placeholder bar, no shimmer. **E5**: while find is open (§2.7.10) the anchor's place holds a `TextField` in the system search style (rounded border, `magnifyingglass` leading, clear button when non-empty), prompt "Find by key or title", at the anchor's one-line height so opening and closing find moves nothing below it. The swap cross-fades (§2.3). |
| 3 | E4 list sections | P1 | `List(selection:)`, `.listStyle(.plain)`, hidden scroll background so the popover material shows, `.listRowSeparator(.hidden)` on every row: no separators, no boxes. Sections in this order: "Needs you", then one section per Jira status name ordered by stage (in progress, to do, done, unknown) and by name within a stage. **Section title**: the title in `.body` semibold `.primary`, then the count in `.body` regular `.secondary` `.monospacedDigit()` after an 8 pt gap ("Needs you  2"); 16 pt above each title (8 pt above the first), 4 pt below; no symbol, no fill, no rule. Done-stage sections show the system disclosure indicator before the title and start **collapsed** on every open (§2.7.11); no other section collapses. The "Needs you" title carries its count only; capping is said by the anchor, the status line and E9. |
| 4 | Statement block (E10 body) | P1 | Only when the state has one (§4.3): at the top of the list region, above the sections, inset 12 pt: body `.callout` `.secondary`, at most 3 lines; then its buttons in one row, the default one `.borderedProminent` (Return), any other `.bordered`, `.controlSize(.regular)`. It scrolls with the list. Find statements (no match, still loading) use the same block under the find field. |
| 5 | Rows, and E1 the expanded row | P1 (rows), P0 (E1) | **Collapsed row**: one line, no separator, minimum 24 pt high, inset 12 pt, all items on the first text baseline. Left to right: **E8 gutter** 12 pt wide holding the marker dot when present (§2.3); **stage symbol** 14 pt `.secondary`, then 8 pt; **E6 priority mark** `chevron.up.2` `.secondary`, only for a not-done issue at a top priority (§2.5), part of the summary's text run with a 4 pt gap after it, so it shifts only that row's text; **summary** `.body` `.primary`, tail truncation, never narrower than 160 pt, taking all remaining width; **E6 trailing due** (§4.4), `.callout` `.secondary` `.monospacedDigit()`, at most 64 pt, 8 pt before it; red (`.red`) only when the issue is overdue, in "Needs you", and not selected; absent when there is no due date or the issue is done. In find results the trailing slot shows the **key** instead (`.callout.monospaced()` `.secondary`, up to 104 pt, middle truncation beyond), so the summary keeps at least 160 pt there too (OD-V3). Budget at 380 pt: 356 content − gutter 12 − stage 22 − gap 8 − due 64 = 250 pt of summary (210 pt in find results); estimates from the type roles, verified by `longStrings`. **E1 expanded row** (OD-V1): the selected row's line takes the system selection highlight and its summary turns semibold and may wrap to **2 lines** (tail truncation, full text in the accessibility label and in Jira); every item in the highlighted line uses the selection's text colour, so red never sits on the highlight. Below it, **four fixed lines**, indented to the summary's leading edge (46 pt from the window edge), with no background, card or border: line 1 the status name `.callout` (tail truncation at 140 pt) then E7 "Move to…" (`.bordered`, `.controlSize(.small)`; absent with no transitions), and trailing the marker word "New" or "Changed" in `.callout` `.secondary`; line 2 the reason in words, `.callout` `.secondary` `.monospacedDigit()`: the due phrase then the priority phrase (§4.3); line 3 "Changed in Jira {age}" `.callout` `.secondary`; line 4 the metadata `.callout` `.secondary`: `hash` asset + key in `.monospaced()`, `project` asset + assignee or "Unassigned", type, project (owner-restored icons, template-rendered), tail truncation, then trailing A1 "Open in Jira", `.borderedProminent`, `.controlSize(.small)`, the default action (Return). Each line is one line. 4 pt between lines, 8 pt below line 4. The expansion therefore adds a fixed height (four lines, plus one when the summary takes its second line) whatever the issue holds. Move pending, outcomes and failures render inside these lines (§3), never adding one. The four lines are a separate, non-selectable list row (`selectionDisabled()`) directly after the selected row, so the highlight covers only the row line; ↑↓ are routed by the window's key monitor (§2.6), so the arrows never land on it. Each issue appears once. |
| 6 | E9 capped notice | P3 | Last row of the list, `.footnote` `.secondary`, trailing link "Open search results" (Route `searchResults`, the same destination as the gear menu item). Only when capped. |
| 7 | C4 update notice | P4 | Row "New version available", `.footnote`, link style, only when a newer release exists (P8). Always the last row of the window, below the list, outside the scroll area (owner decision). |

**Trade-offs (recorded).** (1) Collapsed rows in "Needs you" show no status name: the stage symbol shows the category, the status name is in the row's accessibility label (§5) and on line 1 of the expanded row. (2) Collapsed rows show no key (OD-V3): it is in the expanded row, the accessibility label and find results. (3) The expanded summary shows 2 lines, one fewer than revision 3's detail, so the expansion's height varies by at most one line (A25); the full text is in the accessibility label and in Jira.

### 2.3 Tokens (Presentation layer, `DesignTokens`)

| Token | Value | Use |
| --- | --- | --- |
| `space.xs` / `s` / `m` / `l` | 4 / 8 / 12 / 16 pt | only these four (`COMP-03`); at most three vertical values per zone (`COMP-18`) |
| `layout.width` | 380 pt | popover width |
| `layout.maxHeight` | 620 pt | cap before scrolling (A7) |
| `layout.rowMin` | 24 pt | list rows, icon hit areas |
| `layout.gutter` | 12 pt | leading marker gutter on every row |
| `layout.expandedSummaryLines` | 2 | E1 summary cap (OD-V1); collapsed rows show 1 |
| `layout.expansionLines` | 4 | fixed lines added under the selected row; the window reserves one expansion (§2.1) |
| `layout.rowSummaryMin` / `rowDueMax` / `rowKeyMax` | 160 / 64 / 104 pt | row width budget (§2.2, order 5); the key only in find results |
| Type roles | `.title2` semibold (anchor), `.body` semibold (section titles; the expanded summary), `.body` (row summary), `.callout` (trailing due; the expanded row's lines; keys, monospaced, in the expanded row and find results; statement body), `.footnote` (status line, notices) | four sizes, two weights, two text colours plus selection (`COMP-02`) |
| Colour roles | `.primary`, `.secondary`, accent (A1 and selection only), `.red` on overdue due text only (unselected "Needs you" rows), always the text itself, never a fill | semantic only; no hex; no per-project or per-status colour |
| Stage symbols | to do `circle`; in progress `circle.lefthalf.filled`; done `checkmark.circle.fill`; unknown `circle.dashed` | the signature move: Jira's status category drawn as a fill state, readable in monochrome; rows only |
| Priority mark | `chevron.up.2`, `.secondary`, at the row text's scale | top priority only (§2.5); never coloured |
| Marker dot | `circle.fill` drawn at 6 pt, centred in the 12 pt gutter, `.secondary`; one dot for both "New" and "Changed"; accessibility label "New" or "Changed" | rows only; the expanded row names it in words |
| Attention-line symbols | stale `clock`; offline `wifi.slash`; unreachable, server error, unreadable and query rejected `exclamationmark.triangle`; sign-in rejected `person.crop.circle.badge.exclamationmark`; account not confirmed `person.crop.circle.badge.questionmark` | attention variant only; a failure inside the budget is a quiet text line with no symbol |
| Chrome symbols | gear `gearshape`; done-stage disclosure: the system section indicator | no other icons in the window chrome |
| Motion | expand and collapse of a row: system default animation (about 200 ms), the collapsing and expanding rows animating together; anchor and find field swap: 150 ms cross-fade; list insert/remove, the moved row's re-sort and numeric count transitions: system default; nothing else moves, the header never animates. Phase 1 check (A25): hold ↓ through the list; if the expansion lurches or animations stack, switch to the fallback model of §2.7.9. | Reduce Motion: all immediate |

SF Symbol names must be checked in the SF Symbols app before build (limitation §14).

### 2.4 Signature move (dealt direction, inside the native register)

Keyboard functions, terminal style, with native controls: the window is fully operable as "type, then Return". Typing any letter opens find with that letter (OD-V2), so typing a key such as `abc-123` and pressing Return opens it whether or not it is in the list; ↑↓ move the selection, and the expansion with it, from the list or from inside the find field; → opens the Move menu (the same key that opens a submenu in today's `NSMenu`), and ↓ then Return chooses a transition. Keys render as monospaced codes in the expanded row and in find results, counts and times in tabular digits, rows in one calm line. Only the rows that expand or collapse, the changed count and a moved row animate; the header never does. The direction's status and command rails are not carried (OD-V1).

### 2.5 Ranking rule ("Needs you", OD2)

Owner definition (2026-12-22, OD2; the 2-day window confirmed by OD9): an issue needs you when it is **assigned to you**, **not done**, and **overdue, due within the next 2 days, or High or Highest priority (or equivalent)**.

| Condition | Rule | Source |
| --- | --- | --- |
| Assigned to you | the assignee matches the signed-in identity (below): Cloud `fields.assignee.accountId`; Server/Data Center `fields.assignee.name`, compared case-insensitively. Unassigned issues and issues assigned to anyone else never need you. | OD2; P18 to P20; A17 |
| Not done | `status.statusCategory.key` is not `done`; a missing category counts as not done | OD2; A2 |
| At least one reason | the table below, on the local calendar day | OD2, OD9; A5, A18 |

| Reason | Rule (local calendar day) | Detail label | Row label | Strength |
| --- | --- | --- | --- | --- |
| Overdue | `duedate` before today | "Overdue by 1 day", "Overdue by 4 days" | Overdue | 1 |
| Due today | `duedate` is today | "Due today" | Today | 2 |
| Due tomorrow | `duedate` is today + 1 | "Due tomorrow" | Tomorrow | 3 |
| Due in 2 days | `duedate` is today + 2 | "Due in 2 days" | In 2 days | 4 |
| Top priority | `priority.name` is "Highest", "High", "Blocker" or "Critical" (case-insensitive) | "Highest priority" (the Jira name + "priority") | the Jira name | 5 |

Order inside "Needs you": strongest reason, then earlier due date, then priority strength, then most recently changed in Jira, then key. The status item count is the number of these issues, from the fetched issues only (A12). An issue that has a reason but does not need you (assigned to someone else, unassigned, or the identity not known) stays in its stage group, shows its due as plain `.secondary` text on its row (never red) and its reason in words on line 2 of its expanded row (§2.2), and stays out of "Needs you" and the count. Done issues show no reason. Markers ("New", "Changed") never make an issue need you.

**Recognised and unranked priority names (A5).** Recognised: the four top names above, and the other default names "Medium", "Low", "Lowest", "Major", "Minor", "Trivial" (not top), case-insensitive. Any other non-empty name is **unranked**. A not-done issue assigned to you with an unranked priority enters "Needs you" only when a due reason applies. Otherwise it stays in its stage group, and the count becomes a lower bound: the status item shows "N+" or "0+" (§2.5a), the anchor reads "Nothing found that needs you" with a statement line naming the unranked priority (§4.3), and line 2 of the issue's expanded row reads "{name} priority, not ranked by JiraBar". JiraBar therefore never states an all-clear it cannot verify on a custom scheme. Which custom names should count is an owner question (§8 Q10). In copy, `{topPriorities}` names the scheme in use: "Highest or High priority" when the fetched issues use a Cloud default name, "Blocker or Critical priority" when they use a Server default name, otherwise "Highest, High, Blocker or Critical priority".

**Signed-in identity and its retry policy (OD7, A17).** Sources, in order; the first that answers is the identity:

| Instance | Source | When it runs |
| --- | --- | --- |
| Any | the identity digest in the cached snapshot (A9), for the same account signature | at launch, before any request |
| Cloud | `accountId` from `GET /rest/api/3/myself` (P18) | at launch before the first search; on a site or credential change; before each refresh while the identity is not known |
| Server/Data Center | `X-AUSERNAME` header of each search response (P19) | every refresh; no extra request |
| Server, header absent | the configured username `jiraServerUsername` (P20, A23), when not empty | every refresh; no request |
| Server, header and username absent | `name` from `GET /rest/api/2/myself` (P20) | before each refresh while the identity is not known |

The cache stores only a digest of the answer (SHA-256 of the `accountId`, or of the lowercased username); matching hashes the assignee's `accountId` or lowercased `name` the same way. A source that answers with a different identity than the cached digest clears the cache (§6.4). A Server response whose `X-AUSERNAME` is `anonymous` is a rejected sign-in, as in the existing credential check (P11, P19).

`IdentityPolicy` (pure, §6.2) holds three states:

1. **Known.** Normal ranking.
2. **Checking.** No source has answered, and fewer than 3 probe failures have been counted. "Needs you" is omitted and issues are listed by stage; the status item dims with no count (OD7); the anchor holds the checking statement with "Try again" in its statement block (§4.3). The probe re-runs before each refresh (timer, wake, network return, Refresh, Try again); there is no extra timer.
3. **Not confirmed.** 3 consecutive counted probe failures, or at once when a Server answers `GET /rest/api/2/myself` with 401 while its search succeeds (the server does not report the user for this token; P19 source comment). The status item shows "!" (OD7); the status line shows the action-needed line with "Open Settings" (focused on the sign-in, and on a Server personal access token on the username field, `.considered/settings/DESIGN.md` §3); the statement block offers "Open Settings" (prominent, default) and "Try again". Probing continues before each refresh, except after a Server 401, which re-probes only on Try again or a site or credential change.

A probe failure counts only when the search in the same refresh succeeded. When the search fails too, the sync state governs (offline, unreachable, sign-in rejected) and the count stays where it was, so a launch before Wi-Fi joins never escalates. Any probe success resets the count; a site or credential change resets the count and discards the cached digest. Launch order: render the cache with its digest, then (Cloud) `/myself` followed by the search, or (Server) the search. A failed `/myself` at launch leaves a cached identity known, so "Needs you" never flashes off while the network comes up.

### 2.5a Status item content (OD1, OD6, OD7)

Owner decisions: the needs-you count, and the mark alone when nothing needs you (OD1); the honest variants, with the plain mark only when it is verified that nothing needs you (OD6); dim while the identity is checked, "!" once it is not confirmed (OD7).

| Variant | Shows | When | Source |
| --- | --- | --- | --- |
| Count | mark + N; "N+" when the count is a lower bound | verified current (fresh, or failed inside the budget, §3 precedence 5 and 6), identity known, N ≥ 1; a lower bound when the set is capped or any of your not-done issues has an unranked priority | OD1, OD6; F2 |
| Mark alone | mark | verified current, identity known, N = 0, not capped, and no unranked priority among your not-done issues | OD1, OD6 |
| None found, lower bound | mark + "0+" | verified current, identity known, N = 0, and capped or an unranked priority | OD6 (capped); the unranked case applies OD6's rule, confirmed by OD12 (§8 Q10, ledger S-21) |
| Dim | the mark and any kept count drawn with `appearsDisabled = true` | loading without cache; stale, with or without a failure (§3 precedence 3 and 4); unavailable without cache for an offline, unreachable, server or unreadable cause; identity checking (no count) | OD6, OD7 |
| Needs action | mark + `exclamationmark.circle` in place of the count, not dimmed | sign-in rejected, query rejected, invalid site, unconfigured, account not confirmed | OD6, OD7 |

Precedence when several hold: needs action > dim > count; "+" applies to whichever count shows. "0" alone never shows. The window's anchor follows the same variant: "{n} need you", "At least {n} need you" when "+" shows, "Nothing needs you" only with the plain mark (§4.3). The accessibility label (§4.1) states the condition. Phase 1 checks that the dim variant reads apart from the plain mark in a grayscale capture (A11Y-03); if it does not, the owner is asked before any shape is added, because the status item design is the owner's.

### 2.6 Keyboard map

All keys below are routed by the window's key monitor (`NSEvent.addLocalMonitorForEvents(matching: .keyDown)`, installed while the popover or panel is shown and removed when it closes; it acts only on events for that window and not while one of its menus is tracking, A24). Keys it does not use dispatch normally.

| Key | Effect |
| --- | --- |
| click status item | open or close the window; focus lands in the list, on the pre-expanded first "Needs you" row, or on the list with nothing selected (also while loading without cache, when typing still opens find for keys, §2.7.7) |
| ⌘Space, type "JiraBar", Return (Spotlight); or double-click JiraBar in Finder | open the window as the reopen panel at the top trailing corner of the active screen (§2.1), focus as above. The keyboard route to the window, whether or not the menu bar shows the status item (A21) |
| a letter or digit, with no ⌘, ⌃ or ⌥ (Shift allowed), while the find field is not being edited | open find in the anchor's place with that character as its text, and focus the field (OD-V2, §2.7.10). The key is consumed, so the list's type-select never sees it. Not in the no-list states |
| ⌘F | open find with empty text and focus it; if find is open, focus the field and select its text |
| ↓ / ↑ (in the find field or the list) | move the selection among issue rows, the "Open {KEY} in Jira" row and done-stage section titles; the expansion follows the selection (§2.7.9). The expansion row itself is never a stop |
| Return | the default action: open the selected issue in Jira; with the "Open {KEY} in Jira" row selected, open that key; with a done-stage section title selected, expand or collapse it; with no selection, the statement block's default button, which is always its one prominent button (§4.3 names it per statement), if it has one; otherwise nothing |
| double-click row | open in Jira |
| → (list focused, or find field empty) | with an issue selected: open the Move menu, an AppKit `NSMenu` of Jira's transitions, in Jira's order, shown at E7 with `popUp(positioning: nil, at:in:)`. No item is highlighted until ↓ or ↑ (A20); Return then moves the issue with the highlighted transition; Esc closes the menu with no move. Nothing happens when the issue offers no transitions. With a collapsed done-stage title selected: expand it |
| ← (list focused, or find field empty) | with a done-stage title or a done-stage row selected: collapse that section and select its title. Otherwise nothing |
| Space | with a done-stage title selected: expand or collapse it. With Keyboard navigation on and a button focused: activate it. In the fallback model of §2.7.9: expand or collapse the selected row |
| ⇧⌘M | open the gear menu (same mechanism as the Move menu) |
| ⌘R | refresh now; also "Try again" |
| ⌘, | open Settings, focused on the field the current problem names, if any |
| ⌘? | JiraBar Help: opens `https://github.com/mamjed-cms/JiraBar#readme` in the default browser (OD10) |
| ⌘Q | quit |
| Esc | with find open: clear its text, close it and restore the anchor and the selection from before find (§2.7.7); with find closed: close the window (activation hand-back, §2.1) |
| Tab / Shift-Tab | focus order below |
| Control-click or right-click a row | context menu: Open in Jira · Move to ▸ (Jira's transitions). Choosing a transition first selects that row, which expands it, so the pending state and the outcome show in the expanded row exactly as for the Move button (F3) |

Discoverability: the Move button's help tag and accessibility hint read "Move to… (→)"; the gear's read "Settings and more (⇧⌘M)"; the gear menu and the secondary-click menu show their key equivalents (⌘R, ⌘,, ⌘F, ⌘?, ⌘Q); "Find" in the gear menu teaches ⌘F, and typing anywhere in the window opens find; the README that JiraBar Help opens lists this keyboard map (fix during build, §15).

**Focus order, macOS Keyboard navigation on.** Initial focus is the list. Tab then follows the visual order and wraps: list → Move (when the expanded row shows it) → Open in Jira (when an issue is expanded) → capped-notice link (when shown) → update row (when shown) → status line button C1 (when shown) → gear → find field (while find is open) → statement block buttons (when shown) → list. Opening find moves focus to the field; Tab from it continues to the statement block buttons, then the list. A conditional control joins the order only while it is shown. Shift-Tab reverses the order. Whether Tab enters the two buttons inside the expanded list row is not documented (A26); if it does not, they are reached by → and Return in both keyboard modes and by VoiceOver, and the order runs list → capped-notice link → update row → C1 → gear → find field → statement block buttons → list.

**Keyboard navigation off.** macOS then moves Tab only between the find field (while open) and the list (`NSApplication.isFullKeyboardAccessEnabled` is false). Every action keeps a key path: Spotlight reopen (open the window), typing or ⌘F (find), Return (open, unlisted key, done-stage title, statement default button), → then ↓ and Return (Move), → and ← (done-stage disclosure), ⇧⌘M (gear menu: Refresh, Settings…, Find, Open search results, Create issue, JiraBar Help, About JiraBar, Quit JiraBar, and the update notice when present), ⌘R (Refresh, Try again), ⌘, (Open Settings, focused), ⌘? (Help), ⌘Q, Esc. The capped-notice link and the update row are both reachable through the gear menu.

### 2.7 Behaviour rules

1. **Cached first (R3, P4).** On launch, the cached snapshot (owner-approved, OD5, §6.4) renders before any request; the first refresh replaces it in one step. Opening the window starts a refresh when the last attempt is older than 60 seconds; content never blanks while it runs.
2. **Selection stability (`SelectionPolicy`, F7).** A refresh keeps the selected key if it is still present. If it left, selection moves to the row that now sits in its place in list order (the next row, across section boundaries), else the previous row; it falls to none only when no rows remain, and then the default applies (A11). The expansion always follows the selection (§2.7.9). The selection is therefore never empty while rows are visible, except in the all-clear default on open, and the all-clear statement never appears as a fallback. Rows inside a collapsed done-stage section are skipped by the fallback; if the selected issue itself moves into a collapsed section, that section expands (§2.7.11). List order and scroll position do not jump while the window is open; new rows insert in place. An outcome for a key that left the list shows in the status line, never under another issue (§3).
3. **Wake and network return (OD8, A22).** `ConnectivityMonitor` wraps `NWPathMonitor` (Network framework; "an observer that you use to monitor and react to network changes"). On `NSWorkspace.didWakeNotification`, JiraBar waits for a satisfied path (at most 60 s), then refreshes once; if the path is still unsatisfied after 60 s, the state becomes offline silently. While the sync state is offline (or the path was unsatisfied at the last failure), a change to a satisfied path triggers a refresh 2 s later (one per change; repeats inside 2 s coalesce). If a wake or network-return refresh fails as offline or unreachable, it is retried once 15 s later before the failure is recorded. A failure that happens while the path is unsatisfied is classified as offline whatever its `URLError` code.
4. **Moves are pessimistic.** Choosing a transition (from E7 or a row's context menu, which selects and so expands the row first) disables Move for that issue, shows "Moving to {status}…" on line 1 of its expanded row with the transition's target status (`to.name`, P17; "Moving {key}…" when Jira sends no target), POSTs (P7), then refreshes. Move outcomes live in `IssueStore`, keyed by issue key and kept apart from the snapshot, so they survive the refresh and render even when the issue has left the list (§3). A held failure or "refresh failed" outcome shows whenever that issue is expanded, in place of lines 2 and 3 (§3), until the outcome clears: on a successful move, a new attempt, or (lost contact and refresh failed) the next successful refresh; the other failure outcomes also clear when the window closes. The success footnote names the status the refreshed issue reports, not the transition's target (F14). No in-app undo is offered or promised. From the keyboard a transition must be highlighted with ↓ before Return commits (§2.6).
5. **Notifications (OD8).** No new kinds. Background refreshes (timer, wake, network return, window open): an offline failure never notifies, whether the window is open or closed; it is carried by the status line and, once the data passes its budget, the dimmed status item. Other background failures render in place while the window is open, and post the existing notification through the unchanged `NotificationGate` when it is closed. A user-clicked Refresh (C1, ⌘R, Try again, Refresh in the gear menu or in the secondary-click menu) that fails always posts the notification, offline included, and also shows in the status line while the window is open (owner commit `708b3ef`, OD8). Move results render in place while the window is open; if it is closed when they finish, the existing notification posts.
6. **Markers (OD4: passive, in the window only).** Baseline = issue keys and their `updated` values at the moment the window last closed (A9, stored in the cache file). "New": key not in the baseline. "Changed": `updated` later than the baseline value. **Own actions (F10):** a key opened in Jira or moved from JiraBar is marked self-touched; when the window next opens, its baseline value is replaced by its latest fetched `updated` before markers are computed, so the edits the developer makes after "Open in Jira" do not mark it "Changed". Self-touched marks clear on that open. On first run (no baseline) no markers show. Markers clear when the window closes. They never post a notification, never change the status item and never make an issue need you.
7. **Find (`FindMatcher`).** Opened by typing or ⌘F (§2.7.10); the field takes the anchor's place. Filters the cached list as you type: key prefix or all words in the summary, case- and diacritic-insensitive (A8). Sections stay; empty sections hide; a collapsed done-stage section with a match shows expanded while the find text is present and returns to its earlier state when find closes. Rows in find results show the key in their trailing slot (OD-V3). Key-shaped text (`letters-digits`) that equals no listed key adds the row "Open {KEY} in Jira", even when listed keys start with that text. That row is first when its letters equal a project key present in the snapshot, and last, after the matches, otherwise. **Selection rule, on every text change (F18):** (a) the listed issue whose key equals the text (case-insensitive); else (b) the "Open {KEY} in Jira" row when its project key is in the snapshot; else (c) the first visible match in section order; else (d) the "Open {KEY} in Jira" row for a project not in the snapshot; with nothing visible, no selection, so the statement block shows the no-match statement and Return does nothing. So "utf-8" selects a title match, not an issue that likely does not exist. The selected match is expanded like any selection; only a visible row is ever expanded. When the find text is cleared (Esc, the clear button, or deleting it), the selection from before typing returns if that issue is still listed, else the default (A11); Esc also closes find and restores the anchor (OD-V2), while the clear button and deleting leave the empty field open. A refresh while find text is present re-applies the filter and keeps the selection if it is still visible, else applies (c) then (d). **While loading without cache (F21)** typing still opens find: key-shaped text offers "Open {KEY} in Jira" by rule (d) (no request is needed to open a key), and other text shows the still-loading statement (§4.3). Find text clears and find closes when the window closes.
8. **Day and clock changes.** On `NSCalendarDayChanged`, `NSSystemClockDidChange` and `NSSystemTimeZoneDidChange`, re-rank the current snapshot without a request and update the status item, the anchor, the trailing due labels and the expanded row; the selection is kept. A test covers a cached snapshot crossing midnight.
9. **Expansion follows the selection (OD-V1).** Exactly one row is expanded whenever an issue row (or the "Open {KEY} in Jira" row) is selected, and none when nothing is or a done-stage title is. On open the first "Needs you" row is selected and expanded and scrolled to the top of the list. When ↓ or ↑ moves the selection, the old row collapses and the new one expands in the same animation (§2.3), and the list's scroll offset is adjusted so the newly selected row's top edge stays where it was on screen (when the collapsing row is above it, the list scrolls up by the collapsed height so the eye's target does not move), then scrolls only as far as needed to show the whole expansion. A click selects and expands without moving the clicked row. Rows below the expansion move; rows above never do, except by that compensation. **Fallback model** (if the phase 1 held-↓ recording shows the list lurching, A25): ↑↓ move a collapsed selection with the system highlight; Space or a click expands or collapses the selected row; the first "Needs you" row still opens expanded; everything else here holds.
10. **Type-to-find (OD-V2, A24).** The window's key monitor (§2.6) handles a keyDown for the window when the find field is not the first responder, no menu is tracking, and the event has no ⌘, ⌃ or ⌥: if its `charactersIgnoringModifiers` start with a letter or a digit, it consumes the event (returns `nil`), opens find with `characters` as the text, and asks the field to take focus. Until the field is the first responder (SwiftUI focus is asynchronous), every further printable key is appended to the find text and Delete removes the last character, so fast typing ("abc-123") loses nothing and never reaches the list. Once the field is focused, the monitor passes text keys through. Space, punctuation, arrows, Return, Esc, Tab and modified keys are not consumed by this rule. No-list states (unconfigured, empty query, unavailable without cache) ignore it. List type-select (`NSTableView.allowsTypeSelect`, on by default, not reachable from SwiftUI) therefore never runs, because no printable key reaches the table. An input method that composes text gets its first keystroke as a raw character; ⌘F opens an empty field for those layouts (§14).
11. **Done-stage sections.** Every section whose status is in the done stage starts collapsed each time the window opens; the state is not stored (no Defaults key). Its title row shows the disclosure indicator, title and faint count, and is a stop for ↑↓. It expands on a click on the title, Return, → or Space with the title selected, while find text matches one of its issues, and when the selection enters it (a move into done, or a find-clear restoring a done issue); it collapses on a click, or Return, ← or Space with its title selected, and on ← from any of its rows (selection moves to its title). Expanding or collapsing never resizes the window; the list scrolls.

---

## 3. Surface-and-state matrix

The status item column follows §2.5a (OD6, OD7). "Dim" = `NSStatusBarButton.appearsDisabled = true`. "!" = an `exclamationmark.circle` symbol attachment in place of the count.

**Precedence (F6).** The header's status line (E3) and the status item show one sync condition at a time, the first that holds: (1) action needed: sign-in rejected, then query rejected, then invalid site, then account not confirmed; (2) unconfigured; (3) failed past budget: the latest attempt failed (offline, host unreachable, Jira server error or unreadable response) and the last success is older than the budget; (4) stale: the last success is older than the budget and the latest attempt did not fail (for example after sleep, before the wake refresh); (5) failed within budget: the same causes as (3) while the data is still inside the budget; (6) fresh. "Refreshing" adds progress in C1's slot to any of them. Capped ("+", "At least" in the anchor, " · first {n} shown", E9) combines with any of them. (1) and (2) show "!"; (3) and (4) dim the status item; under (5) and (6) the count rules of §2.5a apply undimmed. The anchor (E10) is in the past tense whenever the listed data is older than the budget, under any condition. A transient move outcome (4 s) replaces the status line of (5) and (6) only; under (1) to (4) it is announced, and shown in the expanded row when the moved issue is still selected. `PopoverSummary` implements this order, and fixtures cover each pair that can hold together: stale + sign-in rejected, offline within budget + query rejected, offline within budget then past budget (one snapshot, two `now` values), server error within budget, capped + stale, capped + offline within budget, identity checking + stale, account not confirmed + capped.

"E1" below is the selected issue's expanded row; its lines are numbered as in §2.2 (order 5): line 1 status and Move, line 2 the reason in words, line 3 the change time, line 4 metadata and "Open in Jira". Every move outcome renders inside those lines and never adds one.

| State | Trigger | Status item | Status line (E3, C1) | Anchor (E10) and statement block | List (E4, E1, E5) | Actions | Announcement |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Preview | DEBUG launch argument `-JiraBarFixture <state>`, the offscreen `-JiraBarSnapshot <dir>` render (§7.1), or an Xcode preview | per fixture | per fixture | per fixture | per fixture | selection, expansion, find, Done disclosure, Esc and close work; every route that would leave JiraBar or change Jira is inert and says so in a 4 s footnote (§7.1) | none |
| Unconfigured | site or credential missing; on Server the placeholder default `https://jira.example.com` counts as a missing site. An empty query is not missing: it runs "My open issues" (`PRODUCT.md` constraints, OD-Q7) | mark + "!" | empty (the gear stays) | **Connect JiraBar to Jira**; block: what is missing + "Open Settings" (prominent, default; replaces A1) | hidden; find unavailable | Open Settings (Return, ⌘,); gear menu | none |
| Loading, no cache | first fetch in flight | mark, dim, no count | "Loading issues from {site}…" + small progress in C1's slot | redacted placeholder bar, no shimmer | three placeholder rows; typing opens find for issue keys (§2.7.7) | Refresh shows progress | "Loading issues" |
| Fresh, exceptions | success within budget, identity known, ≥ 1 needs you | mark + count ("+" when a lower bound) | "Updated {age}" | "{n} need you" ("At least {n} need you" when a lower bound) | "Needs you" first with its first row selected and expanded (A11), status sections, done-stage sections collapsed | all | on change of count while open: "{n} issues need you" |
| Fresh, all-clear | success, identity known, none need you, not capped, no unranked priority among your issues | mark alone | "Updated {age}" | **Nothing needs you**; block: the scope line, no button | status sections, every row collapsed, nothing selected | all except A1 (no selection) | "Nothing needs you" when it changes |
| Unranked priority, none found | success, none need you, ≥ 1 of your not-done issues has an unranked priority (§2.5) | mark + "0+" | "Updated {age}" | **Nothing found that needs you**; block: scope line + unranked line (§4.3) | status sections, nothing selected | all except A1 (no selection) | "Nothing found that needs you" when it changes |
| Capped, none need you | success, capped, none of the fetched issues needs you | mark + "0+" | "Updated {age} · first {n} shown" | **Nothing needs you in the issues shown**; block: capped scope line | status sections, nothing selected; E9 last row | Open search results | "None of the {n} issues shown need you" when it changes |
| Empty query | success, 0 issues | mark alone | "Updated {age}" | **Your query returns no issues**; block: body + "Open Settings" (prominent, default) | hidden; find unavailable | Open Settings (query focused; Return, ⌘,) | "Your query returns no issues" |
| Refreshing, cache | refresh in flight | unchanged | unchanged text; small progress in C1's slot (replacing C1 if shown) | unchanged | unchanged | Refresh ignores repeats | none (completion announces only on change) |
| Failed within budget | latest attempt failed as offline, host unreachable, server error (5xx) or unreadable response; last success inside the budget | unchanged (§2.5a count rules, undimmed) | quiet line, no symbol, no button: "Offline · updated {age}", "Can't reach {site} · updated {age}", "Jira returned an error ({code}) · updated {age}", "Jira sent a response JiraBar couldn't read · updated {age}" | unchanged | unchanged | all (⌘R, gear menu Refresh); Move stays enabled and explains on use when offline | none for a background refresh (X1); the line, for a user-clicked Refresh |
| Stale | last success older than the budget; latest attempt did not fail | count kept, dim | clock + "Last updated {age}" + "Refresh" | past tense: "{n} needed you when last updated"; all-clear: **Nothing needed you when last updated** with its scope line in the past tense | unchanged | all | "Issues last updated {age}" on open |
| Failed past budget | latest attempt failed as in "Failed within budget"; last success older than the budget | count kept, dim | cause symbol + "Offline · last updated {age}", "Can't reach {site} · last updated {age}", "Jira returned an error ({code}) · last updated {age}" or "Jira sent a response JiraBar couldn't read · last updated {age}" + "Refresh" | past tense, as for stale | unchanged | all; Move stays enabled and explains on use when offline | offline: "You're offline. Showing issues from {age}."; others: the status line text |
| Unavailable, no cache | first fetch failed | offline, unreachable, server or unreadable cause: mark, dim, no count (never "0"); sign-in rejected, query rejected or invalid site: mark + "!" | empty: the anchor carries the condition | the cause as the anchor (§4.3); block: remedy + its default button | hidden; find unavailable | the statement's buttons: "Try again" (Return when default, ⌘R); "Open Settings" (⌘,) | the anchor's text |
| Sign-in rejected | HTTP 401; on Server also 403; or a Server response with `X-AUSERNAME: anonymous` (P11, P19); also a move answered with one of these (F1) | mark + "!" | person badge + "Jira didn't accept your {credential}." (Server 403: "Jira refused access.") + "Open Settings" | unchanged (cached; past tense once the cache is past the budget) | unchanged | Open Settings (credential focused) | same text |
| Query rejected | HTTP 400 with `errorMessages` (P16) | mark + "!" | triangle + "Jira couldn't run your query." + Jira's first message (up to 2 more lines) + "Open Settings" | unchanged (tense as above) | unchanged | Open Settings (query focused) | same text |
| Invalid site | `JiraEndpoints` returns nil | mark + "!" | "The Jira site address isn't valid." + "Open Settings" | unchanged, or the unavailable statement without a cache | unchanged, or hidden | Open Settings (site focused) | same text |
| Identity checking | search succeeds; no identity source has answered; fewer than 3 counted probe failures (§2.5) | mark, dim, no count (OD7) | per precedence (normally "Updated {age}") | **Checking which issues are yours**; block: body + "Try again" (prominent, default) | status sections only, no "Needs you" section, nothing selected | Try again (Return, ⌘R) re-runs the probe and the search | "JiraBar is checking your Jira account" on open |
| Account not confirmed | 3 consecutive counted probe failures, or a Server `/rest/api/2/myself` 401 beside a successful search (§2.5) | mark + "!" (OD7) | `person.crop.circle.badge.questionmark` + "JiraBar couldn't confirm your Jira account." + "Open Settings" | **Can't tell which issues are yours**; block: body + "Open Settings" (prominent, default) + "Try again" | status sections only, no "Needs you" section, nothing selected | Open Settings (sign-in focused; Server personal access token: the username field; Return, ⌘,); Try again (⌘R) | same text |
| Capped | `IssueCountTitle.isCapped` true | count + "+" (with none needing you: the "Capped, none need you" row) | the fresh line appends " · first {n} shown" | "At least {n} need you"; all-clear scoped to "the {n} issues shown" | "Needs you" title with its count only; E9 last row | Open search results | none |
| Find, match | find open; text matches one or more issues | unchanged | unchanged | the find field in the anchor's place | filtered list, the key trailing on each row; the selected match (§2.7.7) expanded; a done-stage section with a match shown expanded | Return opens the selection; Esc clears and closes find | match count via list |
| Find, no match | find open; text matches nothing and is not key-shaped | unchanged | unchanged | find field; block: the no-match statement; no selection | empty; all sections hide | Esc clears and closes; Return does nothing | "No matches" |
| Find, unlisted key | find open; key-shaped, equals no listed key | unchanged | unchanged | find field | the row "Open {KEY} in Jira": first, and selected by rule (b), when its project key is in the snapshot; otherwise after the matches, and selected by rule (d) only when nothing else matches (§2.7.7); when selected it expands to the unlisted-key statement and "Open in Jira" (prominent, default) | Return opens the selection | none |
| Find, while loading | find text typed while "Loading, no cache" holds | mark, dim | loading line | find field; other text: block with the still-loading statement | key-shaped text: the key row only (expanded as above); placeholders | Return opens a key row | none |
| Done-stage section expanded | a click on its title, Return, → or Space on its selected title, a find match, or the selection entering it (§2.7.11) | unchanged | unchanged | unchanged | its rows show; it collapses again on the next open | Return, ←, Space on its title collapse it | none |
| Move pending | POST in flight (from E7, or a row's context menu, which selects and expands the row first) | unchanged | unchanged | unchanged | E1 line 1: "Moving to {status}…" (no target: "Moving {key}…") in place of the status and Move; the row's stage symbol replaced by small progress | others available | "Moving {key} to {status}" |
| Move succeeded, still listed | 2xx, refresh succeeded, key present | per new snapshot | normal | count may change | the row re-sorts into its new section, still selected and expanded (a collapsed section it enters expands, §2.7.11); E1 line 1 shows the status Jira now reports and, trailing, "Moved to {status}" for 4 s in place of the marker word, named from the refreshed issue's status (F14) | all | "Moved {key} to {status}" |
| Move succeeded, left the list | 2xx, refresh succeeded, key absent | per new snapshot | "Moved {key}. It's no longer in your list." for 4 s (precedence above) | count may change | row removed in place; selection and expansion move per §2.7.2 | all | same text |
| Move succeeded, refresh failed | 2xx, then the refresh fails | per the failure's state | "Moved {key} · couldn't refresh" + "Refresh", in place of the failed-within-budget line, until the next successful refresh; under (1) to (4) that state's line shows instead | unchanged | for that issue: E1 line 1 "Moved. Refresh to see its new status." with no Move | Refresh | "Moved {key}. Couldn't refresh." |
| Move failed, needs fields | 400 with field `errors` (P15) | unchanged | unchanged | unchanged | E1 lines 2 and 3 replaced by: "Jira needs more details to move {key} to {status}. Open in Jira to finish." (no target: "…to move {key}. Open in Jira to finish.") | Open in Jira (A1, default) | same text |
| Move failed, sign-in rejected | 401 (P17); on Server also 403 | mark + "!" (Sign-in rejected state) | the sign-in-rejected line + "Open Settings" | unchanged | E1 lines 2 and 3: "Couldn't move {key}. Jira didn't accept your {credential}."; Move enabled again; the status line carries "Open Settings" (credential focused) | Open Settings | same text |
| Move failed, conflicting change | 409 (P17, Cloud) | unchanged | unchanged | unchanged | E1 lines 2 and 3: "Jira reported a conflicting change to {key}. Try the move again." Move enabled again; a refresh runs | Move (→) | same text |
| Move failed, not accepted | 400 without field errors, Data Center 500 (P17), a Cloud 403, or any other non-2xx | unchanged | unchanged | unchanged | E1 lines 2 and 3: "Jira didn't accept this move ({code}). Open in Jira to move it there." then Jira's first `errorMessages` line when the body has one, tail-truncated to the two lines (full text in the accessibility label); a refresh runs | Open in Jira (A1, default) | same text |
| Move failed, not found | 404 (P17) | unchanged | unchanged | unchanged | E1 lines 2 and 3: "Jira couldn't find {key}, or you can't view it. Open in Jira to check." then a refresh runs; the row leaves on refresh if absent | Open in Jira | same text |
| Move failed, offline | no network; the request was not sent | unchanged | per precedence (offline line) | unchanged | E1 lines 2 and 3: "Couldn't move {key}: you're offline. Move it again when you're connected." Move enabled again | Move, once connected | same text |
| Move failed, lost contact | host unreachable or timed out after the request may have reached Jira | unchanged | per precedence | unchanged | E1 lines 2 and 3: "JiraBar lost contact with {site} while moving {key}. Refresh to see its status." Move stays disabled until a refresh succeeds | Refresh (⌘R) | same text |
| Issue gone between refreshes | key absent from new snapshot | per snapshot | normal | count may change | if it was selected: the row now in its place, else the previous row, expanded (§2.7.2) | all | none |
| Opened as a panel | reopen from Finder or Spotlight (§2.1) | per state | per state | per state | per state | all; Esc, deactivation or a status item click closes it (the click then opens the popover) | none |
| Long strings | summary to 255 chars; long status, priority, assignee and project names; keys to 17 characters | n/a | the attention line wraps to at most 3 lines | a statement headline wraps to at most 2 lines | collapsed rows: summary 1 line, tail truncation; E1: summary 2 lines, each other line tail-truncated; full text of each in the accessibility label; section titles truncate tail | n/a | n/a |
| Very many | maxResults in the hundreds | count may reach "99+" width | n/a | n/a | list scrolls; lazy rows; "Needs you" shows all of its rows; done-stage sections collapsed | n/a | n/a |
| Null fields | no due date, priority, assignee, or `updated` | n/a | n/a | n/a | rows: no trailing due, no priority mark; E1 line 2 "No due date · No priority", line 3 "Last change time not available", line 4 "Unassigned"; an unassigned issue never needs you | n/a | n/a |

---

## 4. Copy

Sentence case. `{site}` = `acme.atlassian.net` or the Server host; `{age}` = `Date.RelativeFormatStyle` (numeric, abbreviated units, system wording), refreshed each minute by `TimelineView(.everyMinute)`; under one minute reads "just now". `{credential}` = "email and API token" (Cloud), "personal access token" (Server PAT), "username and password" (Server basic). `{status}` = the transition's target status name (P17) in pending and failure copy; in the "Moved to {status}" success footnote, the status name the refreshed issue reports (F14). `{topPriorities}` per §2.5. All strings live in a String Catalog with plural variants.

### 4.1 Status item accessibility labels

| State | Label |
| --- | --- |
| Count > 0 | "JiraBar, 2 issues need you, updated 3 minutes ago" (lower bound: "at least 2 issues need you") |
| None | "JiraBar, nothing needs you, updated 3 minutes ago" |
| Capped, none found | "JiraBar, none of the 10 issues shown need you, more match your query, updated 3 minutes ago" |
| Unranked priority, none found | "JiraBar, nothing found that needs you, 2 of your issues use a priority JiraBar doesn't rank, updated 3 minutes ago" |
| Failed within budget | the count sentence, then the cause: "JiraBar, 2 issues need you, offline, updated 3 minutes ago" |
| Stale or failed past budget | "JiraBar, 2 issues needed you as of 40 minutes ago, not current" (offline: "…, offline, not current") |
| Action needed | "JiraBar, needs attention: Jira didn't accept your email and API token" (the state's rail sentence) |
| Unconfigured | "JiraBar, needs attention: not set up" |
| Loading | "JiraBar, loading issues" |
| Identity checking | "JiraBar, checking your Jira account, issues not ranked yet" |
| Account not confirmed | "JiraBar, needs attention: couldn't confirm your Jira account" |
| Help (all states) | "Click to show issues. Control-click for commands." |

### 4.2 Status line (header, E3)

| State | Copy | Button (C1) |
| --- | --- | --- |
| Fresh | Updated {age} (capped: Updated {age} · first {n} shown) | none (⌘R; gear menu "Refresh") |
| Refreshing | the current line, unchanged | progress in C1's slot |
| Loading | Loading issues from {site}… | progress |
| Failed within budget (quiet, no symbol) | Offline · updated {age} / Can't reach {site} · updated {age} / Jira returned an error ({code}) · updated {age} / Jira sent a response JiraBar couldn't read · updated {age} | none (⌘R; gear menu "Refresh") |
| Stale | Last updated {age} | Refresh |
| Failed past budget: offline | Offline · last updated {age} | Refresh |
| Failed past budget: unreachable | Can't reach {site} · last updated {age} | Refresh |
| Failed past budget: server error | Jira returned an error ({code}) · last updated {age} | Refresh |
| Failed past budget: unreadable | Jira sent a response JiraBar couldn't read · last updated {age} | Refresh |
| Sign-in rejected | Jira didn't accept your {credential}. | Open Settings |
| Server 403 | Jira refused access. | Open Settings |
| Query rejected | Jira couldn't run your query. {Jira's first error message} | Open Settings |
| Invalid site | The Jira site address isn't valid. | Open Settings |
| Account not confirmed | JiraBar couldn't confirm your Jira account. | Open Settings |
| Moved, left the list (4 s) | Moved {key}. It's no longer in your list. | none |
| Moved, refresh failed | Moved {key} · couldn't refresh | Refresh |

### 4.3 Anchor, statement block and expanded row

In this table a **bold** first line is the anchor (E10) for a statement; the text after it is the statement block's body, then its buttons.

| State | Copy |
| --- | --- |
| Anchor, issues need you | "{n} need you" with plural variants ("1 needs you", "2 need you"); lower bound: "At least {n} need you"; past the budget: "{n} needed you when last updated" (lower bound: "At least {n} needed you when last updated") |
| Expanded row, line 1 | the status name, then the button "Move to…"; trailing the marker word "New" or "Changed" (`.secondary`) |
| Expanded row, line 2 (the reason in words) | the due phrase, then the priority phrase, joined by " · ". Due phrase: "Overdue by 1 day", "Overdue by 4 days", "Due today", "Due tomorrow", "Due Thu 24 Dec" (any later date, weekday and short date), or "No due date". Priority phrase: the Jira name + "priority" ("Highest priority"), unranked "{name} priority, not ranked by JiraBar", or "No priority". For an issue that needs you, these are its reasons, strongest first; for any other issue, done ones included, the same words state the facts |
| Expanded row, line 3 | "Changed in Jira 3 h ago" or "Last change time not available" |
| Expanded row, line 4 | "ABC-123 · {assignee} · Bug · Web" (with the hash and project icons); "Unassigned" when there is no assignee; then the button "Open in Jira" |
| Move button | Move to… (menu items are Jira's transition names, in Jira's order) |
| No transitions | status renders as text; no Move button |
| All-clear (fresh) | **Nothing needs you** / "None of the 12 issues from your query is assigned to you and overdue, due within 2 days, or at {topPriorities}." |
| All-clear (unranked priority) | **Nothing found that needs you** / the fresh scope line / "JiraBar doesn't rank the priority “{name}”, used by {n} of your issues." (two or more names: "JiraBar doesn't rank the priorities “{name}” and “{name}”, used by {n} of your issues.") |
| All-clear (capped) | **Nothing needs you in the issues shown** / "None of the 10 issues shown is assigned to you and overdue, due within 2 days, or at {topPriorities}. More match your query in Jira." |
| All-clear (stale) | **Nothing needed you when last updated** / same scope line in the past tense |
| Empty query | **Your query returns no issues** / "Change the query in Settings to see issues here." / button "Open Settings" (prominent, default) |
| Unconfigured | **Connect JiraBar to Jira** / "Add {missing parts} in Settings." where missing parts is a list of "your Jira site" and "your email and API token" (or "a personal access token", "your username and password"); a query is never a missing part, because an empty query runs "My open issues" (OD-Q7) / button "Open Settings" (prominent, default) |
| Unavailable, offline | **You're offline** / "JiraBar loads your issues when you're connected." / button "Try again" (prominent, default) |
| Unavailable, unreachable | **Can't reach {site}** / "Check the site address in Settings, or try again." / buttons "Try again" (prominent, default), "Open Settings" (bordered) |
| Unavailable, server error or unreadable | **Jira returned an error ({code})** or **Jira sent a response JiraBar couldn't read** / "Try again in a few minutes." / button "Try again" (prominent, default) |
| Unavailable, rejected sign-in | **Jira didn't accept your {credential}** / "Check your sign-in in Settings." / button "Open Settings" (prominent, default) |
| Unavailable, Server 403 | **Jira refused access** / "Check your sign-in in Settings." / button "Open Settings" (prominent, default) |
| Unavailable, rejected query | **Jira couldn't run your query** / "{Jira's first error message}" / button "Open Settings" (prominent, default) |
| Identity checking | **Checking which issues are yours** / "JiraBar hasn't confirmed your Jira account yet and tries again with each update. Issues are listed by status until then." / button "Try again" (prominent, default) |
| Account not confirmed | **Can't tell which issues are yours** / "JiraBar couldn't confirm your Jira account, so no issue is marked “Needs you”. Check your sign-in in Settings." / buttons "Open Settings" (prominent, default), "Try again" (bordered) |
| Account not confirmed (Server personal access token, `/myself` 401) | **Can't tell which issues are yours** / "Your Jira server doesn't say who is signed in with this token. Add your Jira username in Settings so JiraBar can mark your issues." / buttons "Open Settings" (prominent, default; username field focused), "Try again" (bordered) |
| Find, no match (block under the find field; no anchor) | "No issue here matches “{text}”. Press Esc to clear." |
| Find, still loading (block under the find field) | "Issues are still loading. Type an issue key, such as ABC-123, to open it now." |
| Find, unlisted key (the key row, expanded) | row line "Open {KEY} in Jira"; expansion: "This issue isn't among the issues shown here." / button "Open in Jira" (prominent, default) |
| Move pending (line 1) | Moving to {status}… (no target: Moving {key}…) |
| Move succeeded (line 1, trailing, 4 s) | Moved to {status} |
| Move succeeded, refresh failed (line 1) | Moved. Refresh to see its new status. |
| Move failures (lines 2 and 3) | see the §3 "Move failed" rows, one per class with its remedy (copy is final there) |

### 4.4 List, find and chrome

| Element | Copy |
| --- | --- |
| Section titles | "Needs you" + count, capped or not; otherwise Jira's status name, as Jira returns it, + count |
| Row trailing due | overdue "1d late", "12d late"; "Today"; "Tomorrow"; within the next 6 days the short weekday ("Thu"); later, day and short month in the locale's order ("8 Jan"), with the year only when it is not the current or next calendar year; done issues and issues with no due date show none. `Date.FormatStyle` for weekday and date, String Catalog plural variants for "{n}d late" |
| Row priority mark | the `chevron.up.2` symbol only, no text; its words are in the row's accessibility label and E1 line 2 |
| Row trailing key (find results only) | the issue key, monospaced (OD-V3) |
| Markers | rows: one dot, with the accessibility label "New" or "Changed"; expanded row: the word "New" or "Changed" |
| Capped notice (Server, total known) | "Showing 10 of 23 issues. “Needs you” checks only these." + link "Open search results" |
| Capped notice (Cloud, no total) | "Showing the first 10 issues. More match your query." + link "Open search results" |
| Find prompt | Find by key or title |
| Find, unlisted key row | Open {KEY} in Jira |
| Move button | label "Move to…"; help tag and accessibility hint "Move to… (→)" |
| Gear (C3) | icon `gearshape`, accessibility label "Settings and more", help "Settings and more (⇧⌘M)" → Refresh (⌘R) · Settings… (⌘,) · Find (⌘F) · Open search results · Create issue · JiraBar Help (⌘?) · About JiraBar · Quit JiraBar (⌘Q) · New version available (when present) |
| Done-stage title | Jira's status name + count; accessibility value "collapsed" or "expanded" |
| Fixture label (fixture launch and snapshot only) | "Fixture · {state}" in `.footnote` `.secondary` in a footnote row at the window foot, above the update row; the 4 s inert-route notice (§7.1) shares that row; never replaces state content |
| Update row | New version available |
| Secondary-click menu | Refresh (⌘R) · Settings… (⌘,) · JiraBar Help (⌘?) · About JiraBar · Quit JiraBar (⌘Q) · New version available |

Copy check (`JOB-12`, `HON-01`): every behaviour stated above traces to P1 to P20 or R1 to R8 (and the `PRODUCT.md` constraint that an empty query runs "My open issues", OD-Q7), to an owner decision (OD1 to OD12, OD-V1 to OD-V3), or is a behaviour this specification builds (ranking rule, identity match and retry, cache, markers, find, activation hand-back, automatic recovery on network return). No line claims a notification, undo, follow-up or freshness promise that the build does not perform. "JiraBar loads your issues when you're connected" is true only because §2.7.3 refreshes on network return. "JiraBar Help" opens the README the owner named (OD10).

---

## 5. Accessibility plan

| Gate | Plan | Verification (blocked until rendered) |
| --- | --- | --- |
| A11Y-01, -02 contrast | Semantic colours only; secondary text on the system popover material; red only as overdue due text, which must still meet 4.5:1 (systemRed small text is likely to miss it in the light appearance; §8 Q13 holds the owner's choice if the measurement fails) | Measure light, dark, Increase Contrast, Reduce Transparency, over a busy wallpaper (live capture); the snapshot renders measure against `windowBackgroundColor` only (§14) |
| A11Y-03 colour independence | Stage = symbol fill + status name; overdue = the text "1d late" with red as an extra, never alone; priority = the `chevron.up.2` shape; marker = a dot + accessibility label + the word in the expanded row; status item states = shape ("!", "0+"), dim plus label; selection = system highlight plus the expansion plus VoiceOver selected trait | Monochrome screenshot pass of the snapshot renders; Differentiate Without Colour on; the dim and plain status item side by side in a grayscale capture; if dim does not read, the owner decides any added shape (§2.5a) |
| A11Y-04 focus visible | System focus rings on the find field, buttons and menus; the list selection highlight on the selected row line, and its expansion; no custom focus removal | Keyboard-only run |
| A11Y-05 names | Every icon button has a label ("Settings and more"); status item label per §4.1. A row's label carries what the collapsed row no longer shows (OD-V3): summary, key, the reason in words (or the due phrase for an issue that does not need you), priority, status name, then the marker: "Fix login redirect loop after SSO timeout, ABC-123, overdue by 1 day, Highest priority, In Progress, changed"; a done row: "Update onboarding copy, WEB-12, Done". The "Open {KEY} in Jira" row reads "Open ABC-140 in Jira, not in your list". The expansion's controls: "Move to…" with the hint "Move to… (→)", and "Open in Jira". A done-stage title: "Done, 4 issues", value "collapsed" or "expanded". The find field: "Find by key or title" | VoiceOver pass, including a row with a marker, a "Needs you" row (key, reason and status name heard), a find result and a done-stage title |
| A11Y-06 targets | Rows ≥ 24 pt; the gear 24 × 24 pt hit area; small controls in the expansion keep the system's small-control size; status item system size | Accessibility Inspector |
| A11Y-07 keyboard | §2.6 map and focus order; typed letters reach find before the list's type-select (§2.7.10, A24); the window opens from the keyboard through Spotlight as the reopen panel (§2.1, A21), whether or not the menu bar shows the status item; every action reachable without a pointer with Keyboard navigation on and off; Move needs an explicit ↓ before Return; activation returns to the previous app on close (§2.1); no hover-only function anywhere | Keyboard-only run of all states with Keyboard navigation on and off, starting from Spotlight (⌘Space, "JiraBar", Return) with the status item hidden by a crowded menu bar, including typing a letter (find opens with it, the selection does not jump), ⌘F, Esc twice (find closes, then the window, and activation lands in the previous app), status-item close, → ↓ Return (no item pre-highlighted), ⇧⌘M, the done-stage title with Return, → and ←, Tab into the expansion (A26), and every statement's default button by Return |
| A11Y-08 announcements | `AccessibilityNotification.Announcement` for refresh results that change the count, failures, and move results (including a moved issue that left the list); nothing announced on routine unchanged refreshes (X1), on expansion (VoiceOver reads the newly selected row) or when find opens (focus moves to the field) | VoiceOver pass |
| A11Y-09 motion | `accessibilityReduceMotion` → expand and collapse, the anchor and find swap, row moves and count changes immediate; no shimmer on placeholders | Reduce Motion on |
| A11Y-11 structure | The anchor is the heading (`accessibilityHeading(.h1)`) in every state, statements included (all-clear in each variant, empty, unconfigured, unavailable, identity checking, account not confirmed); while find is open the find field takes its place and the no-match and still-loading lines are plain text; section titles `.isHeader` with `accessibilityHeading(.h2)`; custom rotor `accessibilityRotor("Needs you")` over exception rows | VoiceOver rotor and headings |
| A11Y-12 errors | Every failure in text, beside the thing it blocks, with the remedy: move failures inside the expanded row of the issue they block | State fixtures |
| VoiceOver actions | Every issue row exposes `accessibilityActions`: "Open in Jira", and one "Move to {status}" per transition (the transition name instead when Jira sends no target or two transitions share one), so a collapsed row can be opened or moved without expanding it | VoiceOver actions menu |
| Text size | Semantic text styles only; at the largest system text size the reserved expansion height is computed from the text size on open, rows grow with the text and the list shows fewer rows; tiers never reorder | Largest text setting |

---

## 6. Architecture plan (SwiftUI, Domain and Presentation split)

Networking stays closure-based Alamofire in `JiraClient` (AGENTS.md). Secrets stay in the Keychain. **No new Defaults keys.** `AppDelegate` stays the `@main` coordinator.

### 6.1 Data fields added to the one search

| Change | Where | Why |
| --- | --- | --- |
| `fields` becomes `id,assignee,summary,status,issuetype,project,priority,duedate,updated` (`expand=transitions` unchanged) | `JiraClient.getIssuesByJql` | `priority` and `duedate` drive the ranking; `updated` is the source-update time (R1) and the marker baseline |
| Decode `status.statusCategory.key` (`new`, `indeterminate`, `done`) | `IssueStatus` DTO | The status object already carries its category; no new field needed. Drives stage order and symbols, and excludes done issues from "Needs you" |
| Decode each transition's target status `to` (`name`, `statusCategory`) from the same `expand=transitions` payload | `Transition` DTO gains `to: TransitionTarget?` | Pending and failure copy names the status, not the transition (P17); the menu keeps the transition name |
| Decode `assignee.accountId` beside `name` and `displayName` | `User` DTO | Cloud identity match (P18) |
| Hand back the `X-AUSERNAME` response header with the search result | `JiraClient.getIssuesByJql` completion | Server identity match on the same request (P19) |
| `GET /rest/api/3/myself` for `accountId`: at launch before the first search, on a site or credential change, and before each refresh only while the identity is not known (§2.5) | `JiraClient` (existing `myselfURL`) | Cloud identity (P18) |
| Server only, when a search response has no `X-AUSERNAME` and no username is configured: `GET /rest/api/2/myself` for `name`, before each refresh only while the identity is not known | `JiraClient` (`myselfURL` with the Server API version) | Server identity fallback (P20); 401 here beside a successful search is the "server doesn't report the user" case |
| New optional DTO fields: `Fields.priority: NamedValue?`, `Fields.duedate: String?`, `Fields.updated: String?`, `IssueStatus.statusCategory: StatusCategory?` | `Core/JiraDtos.swift` | All optional so older instances and fixtures still decode |
| Decode Jira error bodies: `errorMessages: [String]?`, `errors: [String: String]?` | new `JiraErrorBody` in `Core/JiraDtos.swift` | Query-rejected copy and move failure copy (P15, P16, P17) |
| No per-issue requests; once the identity is known, one request per refresh | — | Performance constraint (commit `ff6c4bb`) |

### 6.2 Domain (`Core/`, Foundation-only, hostless tests)

`Core/` is compiled into both the app target and the hostless `jiraBarTests` target (the project file's test target lists the synchronized groups `Core` and `jiraBarTests` and has no host app). Everything that must be unit-tested therefore lives in `Core/` and imports only Foundation (and CryptoKit for SHA-256): no AppKit, SwiftUI or Alamofire.

| Type | Responsibility | Tests |
| --- | --- | --- |
| `IssueRecord` | key, summary, statusName, `WorkflowStage` (toDo, inProgress, done, unknown), type, project, assignee? (display name, `accountId` or `name`), `isAssignedToMe` (Bool?, nil when the identity is not known), priorityName?, `PriorityRank` (top, notTop, unranked, none), `JiraDay?` due, `Date?` updated, `[TransitionOption]` (id, name, target status?) | mapping from DTO, Cloud and Server fixtures |
| `SignedInIdentity` | cloud(accountId), server(username), with `digest` (SHA-256 of the `accountId` or the lowercased username); `matches(assignee:)` compares digests | Server case-insensitive compare, nil assignee, `anonymous` classified as sign-in rejected, digest round-trip |
| `IdentityPolicy` | the §2.5 source order and retry policy: `next(state:probeResult:searchSucceeded:configuredUsername:instance:)` → known(identity), checking(failures), notConfirmed(reason: probeFailures or serverDoesNotReport) | 3-failure escalation; failures beside a failed search not counted; Server 401 escalates at once; header absent with a configured username; cached digest at launch; reset on success and on a site or credential change |
| `JiraDate` | parse `yyyy-MM-dd` as a local calendar day; parse `yyyy-MM-dd'T'HH:mm:ss.SSSZ` timestamps | offsets, missing fraction, garbage input |
| `IssueSnapshot` (StatusSnapshot) | issues, `fetchedAt`, `isCapped`, `totalMatching?`, `querySignature` (instance type + site + JQL), `accountSignature` (SHA-256 of instance type + site + email or username; no secret and no plain email or username), `identityDigest?`, `schemaVersion` | Codable round-trip; a changed signature invalidates; no plain identifier in the encoded JSON |
| `SyncFailure` | offline, hostUnreachable, signInRejected(unauthorized, refused, anonymous), queryRejected(message), invalidConfiguration, server(code), unreadable; `classify(statusCode:urlErrorCode:body:usernameHeader:pathSatisfied:)`; an unsatisfied path makes any network error offline (§2.7.3) | every branch, including a DNS error with the path down |
| `MoveOutcome` | per issue key: pending(target?), succeeded(reportedStatus, stillListed), succeededRefreshFailed, failed(needsFields(target?), signInRejected, conflict, notAccepted(code, message?), notFound, offline, lostContact); `classify(statusCode:urlErrorCode:body:instance:pathSatisfied:)` | one test per class: 400 with and without field errors, 401, Server 403, Cloud 403, 404, 409, Data Center 500, offline, timeout |
| `SyncState` | snapshot?, isRefreshing, lastAttemptAt?, lastFailure?, lastAttemptUserInitiated, identity state, configuration (ready or missing parts; the Server placeholder `https://jira.example.com` counts as a missing site) | placeholder host |
| `FreshnessPolicy` | `budget(refreshMinutes:)` = max(2 × interval, 10 min); `evaluate(fetchedAt:now:refreshMinutes:)` → fresh or stale(age) | boundaries at 1, 5, 30, 1440 minutes; exactly at the budget; clock skew (future `fetchedAt`) treated as fresh-but-just-now |
| `NeedsYouPolicy` (Priority) | `reasons(for:today:calendar:)` (all reasons, strongest first), `priorityRank(_:)`, `rank(_:today:calendar:)` → needs-you list (assigned to me only), stage groups, `isLowerBound` (capped or unranked) and the unranked names with their counts | midnight boundaries, today + 2 boundary, time zones, done excluded, unassigned and others excluded, identity not known gives none, recognised non-top names, unranked names, overdue plus top priority, ties, capped flag carried |
| `SelectionPolicy` | `afterRefresh(previous:rows:)` and `afterRemoval` per §2.7.2; `default(rows:)` per A11; `step(from:by:stops:)` for ↑↓ over issue rows, the key row and done-stage titles (never the expansion row), skipping rows of collapsed sections; `sectionsToExpand(selection:collapsed:)` per §2.7.11 | selected row leaves mid-section, last row of a section leaves while "Needs you" has rows, last row of the list leaves, no rows remain; ↓ onto a collapsed done-stage title; a move into a collapsed section expands it |
| `ChangeLedger` | `markers(current:baseline:selfTouched:)` → new or changed; `rebaseline(selfTouched:latest:)` (F10) | first run shows no markers; an issue opened in Jira then edited shows no "Changed" on the next open; an issue changed by someone else does |
| `FindMatcher` | `keyCandidate(_:)`, `matches(_:text:)`, `selection(text:visible:previous:projectKeys:loading:)` per §2.7.7 rules (a) to (d) | lowercase keys, diacritics, multi-word; exact key; unlisted key of a known project with prefix matches; key-shaped word ("utf-8") of an unknown project; no match; while loading; restore on clear |
| `Route` | issue(key), searchResults, createIssue, help (`https://github.com/mamjed-cms/JiraBar#readme`, OD10), settings(focus:), about, releasePage(URL); `url(endpoints:jql:)` for web routes via `JiraEndpoints` | every route, invalid configuration returns nil, help needs no configuration |

Existing `Core/` types stay: `JiraEndpoints`, `JiraAuth`, `IssueCountTitle` (its capped logic feeds `isCapped`), `NotificationGate`, `RefreshInterval`, `CachedSecret`, `VersionComparator`.

### 6.3 Presentation (pure and testable in `Core/Presentation/`; tokens and views in the app target)

| Type | Responsibility |
| --- | --- |
| `PopoverSummary` (Summary) | `make(state:ranked:markers:moves:selection:find:collapsed:now:refreshMinutes:site:authKind:)` → header content: the status line (text, symbol name, severity, C1 route or progress) resolved by the §3 precedence, the anchor text and its tense, and the statement block (body, default button, other button) when the state has one; sections (title, count, done-stage flag, collapsed) and rows (summary, stage, priority mark, marker, trailing item: the due label or, in find results, the key; whether the due is red; each row's accessibility label per §5); the expansion for the selected row (lines 1 to 4, or the move outcome lines that replace lines 2 and 3, per §3); the capped notice; status item content per §2.5a; whether find and typing are available; and the announcement for the change. Copy is resolved here from §4, so every string is unit-testable without views. Foundation only: symbols are SF Symbol names as strings, emphasis is an enum. |
| `RowDueLabel` | the §4.4 trailing due ("1d late", "Today", "Tomorrow", "Thu", "8 Jan") and the E1 line 2 due phrase, from `JiraDay`, today and the calendar; red only when overdue and in "Needs you". Foundation only; tested across midnight, a year end, and today + 6 against today + 7 |
| `StatusItemContent` | title (count, "N+", "0+" or nil), symbol (nil or exclamation), dimmed, accessibility label, help text, per §2.5a (OD6, OD7); one version, no switch |
| `PreviewFixtures` (in `Core/Presentation/`, so tests can run every fixture) | fixed `now` (Tuesday 22 December 2026, 09:30 local), Gregorian calendar, a fixed time zone; the fixture catalogue of §7.1; fictional site, keys, names and summaries only |
| `DesignTokens` (app target) | §2.3 (SwiftUI fonts, spacing, symbols, layout constants) |

The O3 and R5 acceptance test runs every fixture through `PopoverSummary` and asserts that no cached render lacks an age, and that the status item shows the plain mark only when the data is verified current, the identity is known, nothing needs you, the set is not capped and no priority of yours is unranked (OD6).

### 6.4 App layer

| Type | Responsibility |
| --- | --- |
| `AppDelegate` | `@main` coordinator: creates the store and controller, owns the timer (`scheduleRefreshTimer` kept), update check, Settings and About windows (existing reuse logic), wake observer, the day, clock and time-zone observers of §2.7.8, `applicationShouldHandleReopen(_:hasVisibleWindows:)` (§2.1), and, in DEBUG builds, the fixture launch of §7.1 |
| `IssueStore` (`@MainActor`, `@Observable`) | `SyncState`, identity state, ranked result, markers and self-touched keys, selection and the selection from before find, find open and find text, collapsed done-stage sections (reset on every open), `MoveOutcome` per issue key; `refresh(trigger:)` (timer, wake, networkReturn, windowOpen, userInitiated) with the existing generation counter, running the identity probe first while the identity is not known; `move(key:transitionID:)`; posts notifications per §2.7.5; loads, saves and clears the cache |
| `ConnectivityMonitor` | wraps `NWPathMonitor`; publishes satisfied or unsatisfied; drives the wake wait, the network-return refresh and the one delayed retry (§2.7.3) |
| `SnapshotCache` | JSON file in the app's sandbox container (Application Support), atomic writes. Owner-approved (OD5). Holds no credentials (unit test asserts no Keychain value appears), no plain email, username or `accountId` (only the identity digest). Deleted when the query signature changes, when the account signature changes or a response reports a different signed-in identity, and on sign-out (the credential is removed in Settings, which leaves JiraBar unconfigured). |
| `StatusItemController` | `NSStatusItem`, applies `StatusItemContent`, click routing, `NSPopover` and the reopen panel (§2.1), previous-app record and activation hand-back (§2.1), secondary-click `NSMenu` with key equivalents, and the window's key monitor (§2.6) including type-to-find (§2.7.10) and ⌘F |
| Views | `PopoverRootView`, `PopoverHeader` (status line, C1, gear; anchor or find field), `HeaderAnchor`, `StatementBlock`, `FindField`, `IssueListView`, `SectionTitle` (with the done-stage disclosure), `IssueRow`, `ExpandedIssueLines` (the four lines and the move outcome lines), `DueLabel`, `PriorityMark`, `MarkerDot`, `StageSymbol`, `MoveButton` and `GearMenuButton` (both pop up an AppKit `NSMenu` with `popUp(positioning:at:in:)`), `UpdateNoticeRow`, `PlaceholderRows`, `ReopenPanel` |

`JiraClient` signature stays closure-based; the failure path additionally hands back the HTTP status and body, and the search success path the `X-AUSERNAME` header, so `SyncFailure.classify` and `SignedInIdentity` can run in `Core/`.

---

## 7. Phased build plan

| Phase | Scope | Exit |
| --- | --- | --- |
| 0 | This specification (revision 4) | Owner answers §8 Q9, Q12 and Q13 (nonblocking; each has a recommended answer that the prototype builds). The rendered fresh critique runs after the phase 1 rebuild, from the re-frozen `REVIEW-PACKET.md` with the snapshot renders attached |
| 1. Fixtures prototype, rebuilt for revision 4 | §7.1: the revision 3 prototype (`Core/` domain types and policies with tests; `PopoverSummary` with copy and precedence tests; the fixture catalogue; fixture launch) is kept, and its window is rebuilt to the revision 4 layout by the §7.1 rebuild checklist; snapshot mode renders every fixture. No network change. | §7.1 exit checks, then the rendered fresh critique writes `REVIEW.json` |
| 2. Vertical slice: pick the next issue | Real data end to end for the main job only: added search fields, identity sources and retry policy, cache on disk, status item content, popover and reopen panel with the header, the list ("Needs you" with the expanded first row, status sections), Open in Jira (button, Return, double-click), Refresh, activation hand-back, failure classification for offline, unreachable, sign-in rejected, stale, connectivity monitor with network-return recovery and silent background offline failures. The old Preferences window and the old row behaviour for everything else stay. | One week of owner use with local `os_signpost` intervals (§9 signals); RQ1 and RQ5 read |
| 3 | Find (J1-R1) and Move (J1-R2) with all their states; markers (OD4) | State fixtures pass; keyboard-only run with Keyboard navigation on and off (opening from Spotlight, type-to-find, ⌘F, focus order, → ↓ Return with no pre-highlight, ⇧⌘M, the done-stage title keys, activation hand-back after Esc) |
| 4 | Settings surface (`.considered/settings/DESIGN.md`) | its own exit |
| 5. Polish under constraints | dark and light, accent tints, largest text, VoiceOver, Reduce Motion, Increase Contrast, Reduce Transparency, keyboard only | §5 gates verified, not assumed |
| 6. Failures and hardware | first launch, offline with and without cache, login before Wi-Fi joins, stale after sleep, wake before the network returns, overnight stale across midnight, expired token, deleted issue, rejected query; a 13-inch notched display with a crowded menu bar that hides the status item (Spotlight opens the reopen panel, A21) and a secondary display | Measured on hardware, limitations written down |

### 7.1 Phase 1 prototype brief (for the implementer)

**Goal.** A fixtures-driven issue window wired into the real status item. It shows every §3 state from safe fictional data and can be launched straight into a chosen state, so layout, copy, precedence and the keyboard model can be judged, and rendered, before any real data flows (phase 2). Revision 4 keeps the revision 3 prototype's domain, presentation logic, fixtures and launch path, and rebuilds the window to the calmer layout (OD-V1 to OD-V3) by the rebuild checklist below; snapshot mode renders every fixture without Screen Recording permission. Scope rules: this specification is the source of truth; no new Defaults or Keychain keys; no entitlement change; closure-based networking untouched because nothing here calls the network; no change to the existing release behaviour, which keeps running when no fixture or snapshot argument is given.

**Launch.** DEBUG builds only (`#if DEBUG`). Arguments are read from `ProcessInfo.processInfo.arguments` (Apple: "the command-line arguments for the process"), never through `UserDefaults` or `Defaults`, so no defaults key is created or read:

| Argument | Effect |
| --- | --- |
| `-JiraBarFixture <state>` | start in fixture mode on that fixture; the window opens automatically 0.5 s after launch, anchored to the status item |
| `-JiraBarFixture list` | print every fixture name, one per line, and exit with status 0; an unknown name prints the same list to standard error and exits with status 64 |
| `-JiraBarPresentation panel` | open the reopen panel (§2.1) instead of the popover; use it when the menu bar hides the status item |
| `-JiraBarAppearance light` or `dark` | set `NSApp.appearance` for the session, so light and dark captures need no system change |
| `-JiraBarSnapshot <dir>` (optionally with `-JiraBarFixture <state>` or `all`; default all) | snapshot mode: render the window's root view for each fixture offscreen, in light and dark, at 2x and 380 pt wide, with the height the window would take on a 900 pt visible screen; write `<dir>/<state>-light.png` and `<dir>/<state>-dark.png`; print one path per line; exit 0. A missing directory or unknown fixture exits 64. No status item, popover chrome, menus or screen capture: the views are drawn into a bitmap, on `windowBackgroundColor` in place of the popover material. No Keychain, network, cache or notification |

Fixture mode never constructs `JiraClient`, never reads the Keychain, never reads or writes the snapshot cache, never posts a notification, starts no timer, wake or connectivity observer and no update check. Routes that would leave JiraBar (Open in Jira, Open search results, Create issue, JiraBar Help, the release page) and Settings or About log the route with `os_log`, do nothing, and say so for 4 s in the footnote row at the window foot ("Sample data — Opening in Jira isn't available in the prototype."); an unscripted move says the same of "Moving an issue". Choosing a transition plays the fixture's scripted outcome: pending for 1 s, then the outcome. Fixtures with steps advance one step on Refresh (⌘R, C1 or the gear menu); the status line and status item then show the next step. The footnote row also shows "Fixture · {state}" (§4.4).

**Fixed data.** `now` = Tuesday 22 December 2026, 09:30, Gregorian calendar, a fixed time zone; refresh interval 5 min (budget 10 min); signed-in user "Avery Quinn"; colleagues "Sam Rivera", "Noor Haddad"; sites `acme.atlassian.net` (Cloud) and `jira.acme.example` (Server); projects ABC, OPS, WEB; summaries are invented engineering tasks. Nothing comes from a real Jira site, account or person.

**Fixture catalogue.** Every name is a `PreviewFixtures` case and a valid `-JiraBarFixture` value. Each §3 row is covered by at least one fixture; a test asserts the mapping. Revision 4 keeps every existing name and adds two (`doneExpanded`, `moveSucceededIntoDone`); `detailOneLine` and `detailSixLine` keep their names and now test the expansion's height. Every fixture with issues includes at least one done-stage issue, so the collapsed Done section shows in the default renders.

| Group | Fixtures (exact names) |
| --- | --- |
| Setup and loading | `unconfigured`, `unconfiguredPlaceholderHost`, `loading`, `loadingFindKey` (find text "ABC-140"), `loadingFindWords` (find text "login") |
| Fresh | `normal` (1 needs you, 9 others), `exceptions` (2 need you: one overdue by 1 day and Highest, one due today; one "Changed" and one "New" marker; one colleague's overdue issue in its stage group), `allClear`, `unrankedPriority` (none need you; 2 of yours at "Urgent"), `empty`, `refreshing` |
| Capped | `capped` (Server, 10 of 23, 2 need you), `cappedCloud` (Cloud, first 10, 2 need you), `cappedNoneNeedYou` (Cloud) |
| Freshness and failures | `offlineWithinBudget`, `unreachableWithinBudget`, `serverErrorWithinBudget`, `unreadableWithinBudget`, `stale`, `offlinePastBudget`, `unreachablePastBudget`, `serverErrorPastBudget`, `offlineBudgetCrossing` (step 1 at 09:30 within budget, step 2 at 09:45 past it) |
| Unavailable without cache | `unavailableOffline`, `unavailableUnreachable`, `unavailableServerError`, `unavailableSignInRejected`, `unavailableServer403`, `unavailableQueryRejected` |
| Action needed | `signInRejected` (Cloud, cached list), `server403`, `queryRejected`, `invalidSite` |
| Identity | `identityChecking`, `accountNotConfirmed` (Cloud, 3 failures), `accountNotConfirmedServerToken` (Server PAT, `/myself` 401), `identityServerUsernameFallback` (Server basic, no header, "Needs you" shown), `identityCachedAtLaunch` (cached digest, `/myself` failed, "Needs you" shown) |
| Find | `findMatch` ("login"), `findExactKey` ("abc-123"), `findUnlistedKey` ("ABC-140", with ABC-14x prefix matches), `findKeyShapedWord` ("utf-8"), `findNoMatch` ("zebra") |
| Move | `movePending`, `moveSucceededStillListed`, `moveSucceededLeftList`, `moveSucceededRefreshFailed`, `moveNeedsFields`, `moveSignInRejected`, `moveConflict`, `moveNotAccepted` (400 with an `errorMessages` line), `moveNotFound`, `moveOffline`, `moveLostContact`, `moveFromContextMenuFailed` (an unselected row's context-menu move that needs fields), `moveSucceededIntoDone` (new: the selected issue moves to a done-stage status; its collapsed section expands and the row stays selected and expanded) |
| Selection and markers | `selectionFallback` (step 2 removes the selected last row of a stage section while "Needs you" has rows), `issueGone`, `markersSelfTouched` (step 2: an issue opened in Jira and then edited shows no "Changed"; a colleague's edit does), `midnightRollover` (step 2 crosses midnight; due labels and reasons re-rank with no request), `doneExpanded` (new: as `normal`, with the done-stage section expanded and its title selected) |
| Extremes | `longStrings` (255-character summary, 17-character key, long status, priority, assignee and project names, a priority mark and a trailing due on the same row, and a statement headline that wraps), `veryMany` (200 issues), `nullFields`, `detailOneLine` (the selected issue's summary fits one line), `detailSixLine` (the selected issue's summary would need six lines; it shows two) |
| Precedence pairs | `staleSignInRejected`, `offlineQueryRejected`, `cappedStale`, `cappedOffline`, `identityCheckingStale`, `accountNotConfirmedCapped` |

`-JiraBarPresentation panel` combines with any fixture; `exceptions` and `allClear` are the panel captures when a live capture is made (exit check 5).

**Rebuild checklist (revision 4).** Applied to the revision 3 prototype; `Core/` domain types, policies and their tests stay unless named here.

1. **Header** replaces `SyncRail` and `CommandRail`: `PopoverHeader` as a `safeAreaBar(edge: .top)` with the status line (E3), C1 only in attention states or as refresh progress, the `gearshape` gear (C3) top trailing, then the anchor (E10) or the find field (§2.2 orders 1 and 2).
2. **Gear menu** replaces `MoreButton`: `GearMenuButton`, one `NSMenu` in the §2.2 order with key equivalents, ⇧⌘M, Find disabled in no-list states, the update notice last when present (§8 Q12).
3. **Anchor** (`HeaderAnchor`): "{n} need you", "At least {n} need you", the past tense past the budget, statement headlines; redacted while loading. `PopoverSummary` returns its text, tense and the statement block (§4.3).
4. **Statement block** replaces `DetailStatementView`: body and buttons at the top of the list region; Return activates its default button with no selection.
5. **Detail panel removed**: delete `IssueDetailView` and `DetailLineBudget`; the selected row expands in place (`ExpandedIssueLines`, a `selectionDisabled()` row after the selected row) with the four fixed lines of §2.2 order 5 and the summary capped at 2 lines.
6. **Rows** (`IssueRow`): marker gutter dot (`MarkerDot` replaces `MarkerSymbol`), stage symbol, `PriorityMark`, summary, trailing `DueLabel` (replaces `ReasonLabel`); no key, except the trailing key in find results; red only per §2.2; no separators.
7. **Sections** (`SectionTitle`): bold title and faint count, no symbol, no capped qualifier; done-stage sections collapsed on every open and expandable per §2.7.11.
8. **Expansion follows selection** (§2.7.9): one expanded row; scroll compensation on ↑↓; the system default animation; the fallback model behind one switch (`ExpansionMode.followsSelection` or `.onClickOrSpace`) so phase 1 can flip it without a rebuild of the views.
9. **Type-to-find** (§2.7.10): extend the key monitor in `StatusItemController` with the pure `TypeToFindRule` (new, `Core/Presentation/`), ⌘F, ← for done-stage sections, and Return and → on a done-stage title; `FindField` moves into the anchor's place and exists only while find is open.
10. **Height** (`PopoverLayout`): reserve one expansion when any issue row is listed; the window stays fixed while open (§2.1).
11. **Copy and accessibility** (`PopoverCopy`, `PopoverSummary`): the §4 changes (status line without "Updating…", anchor, expanded lines, due labels, gear label, unconfigured without "a query"), the §5 row labels with key and reason, the anchor as the h1.
12. **Fixtures and tests**: add `doneExpanded` and `moveSucceededIntoDone`; update `PopoverSummaryCopyTests`, `PopoverSummaryPrecedenceTests`, `SelectionPolicyTests`, `FixtureCatalogueTests`; add `RowDueLabelTests` and `TypeToFindRuleTests`; snapshot mode (`FixtureSnapshot`, `-JiraBarSnapshot`) renders the new layout unchanged.

**Files.** Every new folder sits inside an existing file-system-synchronized group (`JiraBar/Core`, `JiraBar/Views`, `jiraBarTests`), so the project file needs no edit. `Core/` is compiled into both the app and the hostless test target (§6.2), so everything a test touches goes there, Foundation-only. The table lists the revision 4 set. Files the rebuild checklist removes or replaces are deleted (`SyncRail`, `CommandRail`, `MoreButton`, `IssueDetailView`, `DetailLineBudget`, `DetailStatementView`, `ReasonLabel`, `MarkerSymbol`); helper files the revision 3 prototype added beyond this list (for example `PopoverModel`, `PopoverLayout`, `MenuAnchorView`, `PopoverMenus`, `ClosureMenuItem`, `SyncCondition`, `PopoverContent`, `PopoverSymbols`, `PreviewFixtureIssues`) stay and change only as the checklist requires.

| Location | Files | Target |
| --- | --- | --- |
| `JiraBar/Core/` | `IssueRecord.swift` (with `WorkflowStage`, `PriorityRank`, `TransitionOption`), `JiraDate.swift`, `SignedInIdentity.swift`, `IdentityPolicy.swift`, `IssueSnapshot.swift`, `SyncFailure.swift`, `SyncState.swift`, `MoveOutcome.swift`, `FreshnessPolicy.swift`, `NeedsYouPolicy.swift`, `SelectionPolicy.swift`, `ChangeLedger.swift`, `FindMatcher.swift`, `Route.swift` | app and tests |
| `JiraBar/Core/Presentation/` | `PopoverSummary.swift`, `PopoverCopy.swift` (the §4 strings, in one place), `StatusItemContent.swift`, `RowDueLabel.swift` (new), `TypeToFindRule.swift` (new: pure decision for a key-down: open find with a seed, append, delete, or pass, from the characters, modifiers, whether find is open and focused, whether a menu is tracking, and whether the state has a list), `PreviewFixtures.swift` (`#if DEBUG`), `FixtureLaunchOptions.swift` (pure parser of the arguments above) | app and tests |
| `JiraBar/Views/Popover/` | `DesignTokens.swift`, `PopoverRootView.swift` (starts with the raw `CONTRACT.md` block in a `/* */` comment, byte-identical to revision 4's), `PopoverHeader.swift`, `HeaderAnchor.swift`, `StatementBlock.swift`, `FindField.swift`, `IssueListView.swift`, `SectionTitle.swift`, `IssueRow.swift`, `ExpandedIssueLines.swift`, `DueLabel.swift`, `PriorityMark.swift`, `MarkerDot.swift`, `StageSymbol.swift`, `MoveButton.swift`, `GearMenuButton.swift`, `UpdateNoticeRow.swift`, `PlaceholderRows.swift` | app |
| `JiraBar/Views/StatusItem/` | `StatusItemController.swift` (status item content, click routing, popover, secondary-click menu, activation hand-back, the key monitor with type-to-find), `ReopenPanel.swift`, `FixtureSession.swift` (`#if DEBUG`: holds the fixture state, steps, scripted moves and inert routes), `FixtureSnapshot.swift` (`#if DEBUG`: snapshot mode) | app |
| `JiraBar/AppDelegate.swift` (edit) | in DEBUG, when `FixtureLaunchOptions` parses a fixture, start `FixtureSession` with `StatusItemController` instead of the refresh path, and when `-JiraBarSnapshot` is present run `FixtureSnapshot` and exit; otherwise unchanged. `applicationShouldHandleReopen(_:hasVisibleWindows:)` opens the reopen panel in fixture mode only (the real path waits for phase 2) | app |
| `jiraBarTests/` | `NeedsYouPolicyTests.swift`, `FreshnessPolicyTests.swift`, `PopoverSummaryPrecedenceTests.swift`, `PopoverSummaryCopyTests.swift`, `SelectionPolicyTests.swift`, `FindMatcherTests.swift`, `IdentityPolicyTests.swift`, `MoveOutcomeTests.swift`, `SyncFailureTests.swift`, `ChangeLedgerTests.swift`, `StatusItemContentTests.swift`, `FixtureCatalogueTests.swift`, `FixtureLaunchOptionsTests.swift`, `JiraDateTests.swift`, `RowDueLabelTests.swift` (new), `TypeToFindRuleTests.swift` (new) (Swift Testing, `import Testing`, as the existing tests) | tests |

**Pure and unit-tested (required before any screenshot is judged).**

| Logic | Type | Must prove |
| --- | --- | --- |
| Priority | `NeedsYouPolicy` | the OD2 rule with the OD9 window (overdue, today, today + 1, today + 2; not today + 3) on local days across a time-zone change; done, unassigned and others excluded; recognised non-top names never trigger; unranked names make the count a lower bound; all reasons strongest first; the order inside "Needs you" |
| Freshness | `FreshnessPolicy` | budget = max(2 × interval, 10 min) for 1, 5, 30 and 1440 minutes; fresh one second before the budget and stale at it; future `fetchedAt` |
| Summary precedence | `PopoverSummary`, `StatusItemContent` | the six-level §3 order with every listed pair; "!" for (1) and (2), dim for (3) and (4), undimmed for (5) and (6); a failed-within-budget fixture with `now` moved past the budget becomes dim and its anchor past tense; the anchor matches the status item variant ("At least" exactly when "+" shows; "Nothing needs you" only with the plain mark); the O3 and R5 acceptance test over every fixture (§6.3); every statement names one default button |
| Selection rule | `SelectionPolicy`, `FindMatcher` | §2.7.2 fallback (next, else previous, else none and the default); never none while rows remain except the all-clear default; ↑↓ stops over rows, the key row and done-stage titles only; a selection entering a collapsed section expands it; find rules (a) to (d), including "utf-8" choosing a title match and "ABC-140" choosing the key row |
| Row content | `PopoverSummary`, `RowDueLabel` | no collapsed row carries the key outside find results (OD-V3); every row's accessibility label carries the key and the reason or due (§5); red only on overdue "Needs you" rows; the due labels across midnight and a year end |
| Type-to-find | `TypeToFindRule` | a letter or digit opens find with it as the seed; Shift allowed, ⌘, ⌃ and ⌥ pass; every printable key, punctuation and Space included, appends while find is opening and the field is not yet focused; Delete removes the last character; with find closed, Space, punctuation, arrows, Return, Esc and Tab pass; nothing happens in no-list states or while a menu tracks |
| Also | `IdentityPolicy`, `MoveOutcome.classify`, `SyncFailure.classify`, `ChangeLedger`, `FixtureLaunchOptions` | per §6.2 |

**Exit checks.**

1. `xcodebuild -project jiraBar.xcodeproj -scheme jiraBar -destination 'platform=macOS' build` and `xcodebuild … test` pass; the required suites above, `FixtureCatalogueTests`, `RowDueLabelTests` and `TypeToFindRuleTests` are green.
2. `-JiraBarFixture list` prints every name in the catalogue, the two new ones included; each launches, shows the real status item in its §2.5a variant and opens the window in its state; an unknown name exits with status 64.
3. Fixture and snapshot modes make no network request, Keychain read, cache write or notification: `JiraClient`, `CachedSecret`, the cache and `sendNotification` are not reachable from `FixtureSession` or `FixtureSnapshot` (reviewed in the diff), and a run under the fixture build shows no outgoing connection from JiraBar.
4. A Release build contains no fixture or snapshot code: `strings` on the Release binary finds neither `JiraBarFixture` nor `JiraBarSnapshot`.
5. **Renders.** (a) Snapshot mode: run the DEBUG build with `-JiraBarSnapshot <dir>` (all fixtures) and place the output in `.considered/menu-bar-popover/renders/` as `<fixture>-light.png` and `<fixture>-dark.png`. No Screen Recording permission is needed. The review set is listed in `REVIEW-PACKET.md` "Render evidence"; every other fixture's pair travels with it. (b) Live capture, only if the owner grants Screen Recording permission to the capturing tool (System Settings → Privacy & Security → Screen & System Audio Recording): `screencapture` of `exceptions` and `allClear` in the popover and in the reopen panel, the gear menu open, a Move menu open, and a menu bar close-up of each status item variant (count, "N+", mark alone, "0+", dim, "!"), also converted to grayscale, saved as `renders/live-<fixture>-<presentation>-<light|dark>.png` and `renders/status-<variant>-<light|dark>[-gray].png`. Without (b), the gates that need the real material, menus or the status item stay blocked. Both sets are listed in `renders/RENDER-EVIDENCE.json` from the considered template, validated with `considered render`.
6. **Expansion height and motion.** In the `detailOneLine` and `detailSixLine` renders, the expanded block's heights differ by at most one line and the rows below it start at the same offset plus at most that line. A screen recording (live, needs the same permission) of held ↓ through `exceptions` and `veryMany` shows no lurch and no stacked animations; if it does, switch `ExpansionMode` to the fallback (§2.7.9), record which model shipped, and show the owner both recordings.
7. In the grayscale close-ups the dim status item reads apart from the plain mark; if it does not, the owner is asked (§2.5a).
8. **Keyboard in fixture mode**, Keyboard navigation on and off: typing "abc" in `normal` opens find seeded "abc" with the selection unmoved by type-select, and fast typing of "abc-123" loses no character (A24); ⌘F; Esc closes find and restores the anchor and selection, a second Esc closes the window; ↓↑ move the expansion (A25); Return, → ↓ Return, ⇧⌘M; the done-stage title with ↓, Return, →, ←; Tab into the expansion's buttons (A26; record the result); `open -a` on the running fixture build opens the reopen panel (A21).
9. **Contrast of red due text** (A11Y-01): measure "1d late" in `exceptions` light and dark against the render's background (and against the live capture when made). Under 4.5:1, bring both versions of §8 Q13 to the owner; do not switch silently.

---

## 8. Open questions for the owner (recommended answer first)

### Resolved by owner decisions, 2026-12-22 (`elicited (owner)`)

1. **Status item count.** Resolved (OD1): the needs-you count only; the mark alone when nothing needs you. Declined: today's total count.
2. **Row click.** Resolved (OD3): a single click selects and shows the detail; Return, double-click or "Open in Jira" opens the browser. Declined: single click opens the browser.
3. **New and changed markers.** Resolved (OD4): passive, in the window only; never a notification, never the status item. The marker reads "Changed" (was "Updated"). Declined: leaving markers out.
4. **What counts as "needs you".** Resolved (OD2): assigned to you, not done, and overdue, due within the next 2 days, or High or Highest priority (or equivalent). Declined: "include unassigned issues", "newly assigned", "in progress".
5. **Snapshot cache on disk.** Resolved (OD5): approved, with no credentials, inside the sandbox container, cleared on sign-out or account change. Declined: memory-only, as today (P12).
6. **Status item variants beyond OD1** (ledger S-19). Resolved (OD6): the honest variants. The plain mark only when it is verified that nothing needs you; dim while loading with no cache or when the data is stale; "0+" when capped with none qualifying; "!" when you must act. Identity unknown (OD7): dim while JiraBar retries, then "!" with a sign-in remedy (retry policy §2.5). Declined: your OD1 taken literally (the count or the mark alone, always).
7. **Where "JiraBar Help" goes** (brief R6). Resolved (OD10): `https://github.com/mamjed-cms/JiraBar#readme`. Declined: the upstream `menubar-apps/JiraBar` repository, a separate page.
8. **"Due within the next 2 days".** Resolved (OD9): today, tomorrow and the day after, plus overdue (A18). Declined: today and tomorrow only.

Also decided on 2026-12-22 (OD8), from the review's F13 choice: background offline failures are silent, a user-clicked Refresh still always notifies, and JiraBar recovers automatically when the network returns (§2.7.3, §2.7.5; ledger S-7, S-20).

Final owner decisions, 2026-12-22 (`elicited (owner)`; `FRAME.md` OD11, OD12):

10. **Priority names outside the default schemes** (review F2; ledger S-21). Resolved (OD12): the top priorities are the Jira default names Highest, High, Blocker and Critical (case-insensitive). The other default names stay recognised as not top, and any other name keeps the lower-bound treatment of §2.5: it never enters "Needs you" by priority, makes the count a lower bound ("0+", "N+") and is named in the all-clear. No custom name is added to the top list. Declined: adding the owner's custom scheme names to the top list; treating every unrecognised name as not top.
11. **Dimming while offline inside the freshness budget** (review F6 against OD8's wording). Resolved (OD11): the status item dims for an offline failure only once the data is past its freshness budget, never on the first failed refresh. Inside the budget the count stays undimmed and the window's status line ("Offline · updated 3 min ago") and the accessibility label carry the failure (§3 precedence 5; X1, O5). Declined: dimming as soon as JiraBar is offline at any age.

Owner design decisions, 2026-12-22 (`elicited (owner)`; `FRAME.md` OD-V1 to OD-V3), after the owner judged the built prototype visually cluttered:

- **Layout.** Resolved (OD-V1): Things-style, the selected row expands in place; the fixed detail panel is removed. Declined: revision 3's detail panel above the list.
- **Find.** Resolved (OD-V2): no field at rest; typing a letter or ⌘F opens it in the anchor's place; Esc clears it and restores the anchor. Declined: an always-present find field.
- **Keys on rows.** Resolved (OD-V3): no key on collapsed rows; the key shows in the expanded row and in find results. Declined: the key trailing on every row.

### Open

9. **Capped sets.** Recommended: while the set is capped, Settings adds one line under "Show up to … issues": "Raise the limit, or sort your query by due date, so “Needs you” sees your most urgent issues." Alternative: no guidance beyond the existing capped notice.
12. **"New version available" in the gear menu.** The menu you listed ends with Quit. Recommended (built meanwhile): add "New version available" as the gear menu's last item, only when a newer release exists, as revision 3's More menu did: it keeps your rule that the update notice comes last, and it is the only keyboard path to the update row when macOS Keyboard navigation is off. Alternative: the menu ends with Quit, and the update row is reached only by pointer or Tab.
13. **Overdue red text that misses contrast.** You asked for the trailing due in red when overdue. System red as small text is likely to measure under 4.5:1 on the light popover material. Recommended: build red text (your version) and measure it in phase 1 (§7.1 exit check 9); if it fails, keep "1d late" in `.primary` semibold and put the red on a small `calendar.badge.exclamationmark` symbol before it (revision 3's encoding). Alternative: keep red text and accept the contrast shortfall in the light appearance. Nothing switches without your choice.

## 9. Outcomes served

| Outcome | Statement | Measure | Signal | Acceptance check | Confidence |
| --- | --- | --- | --- | --- | --- |
| O1 | Minimize the time to identify which open issue needs attention now after a focus block | time from window open to first issue opened | `os_signpost` interval `PickNext`: begin on window open, end on Open in Jira | When a focus block ends, the developer can open the issue that needs them first with one click and one Return, without scrolling. (hypothesis) | hypothesis |
| O2 | Minimize the likelihood of opening the browser to decide what to work on next | "Open search results" uses per window open | log event `search.open` / `window.open` | When choosing between issues, the developer can see reason, status, due and last change in the expanded row, moving it with ↑↓. (hypothesis) | hypothesis |
| O3 | Minimize the likelihood of acting on out-of-date issue data without knowing its age | renders of cached data without a visible age (target 0) | unit test over every `PopoverSummary` fixture; log `render.stale` | When the data is past its budget, the developer can see "Last updated {age}" and a dimmed status item before acting. (hypothesis) | hypothesis |
| O4 | Minimize the time to open a mentioned issue by its key or title words | time from window open to issue opened via find | interval `FindOpen` | After a ping, the developer can type a key and press Return to open it, listed or not. (hypothesis) | hypothesis |
| O5 | Minimize the count of interruptions caused by routine refreshes | notifications per day on background refresh; status item changes per day | counters `notify.background`, `statusItem.change` | During a routine day, a refresh that changes nothing changes nothing visible. (hypothesis) | hypothesis |
| O6 | Minimize the number of steps to change an issue's workflow status | clicks or keys from window open to transition success | interval `Move` | After finishing work, the developer can move the selected issue with →, ↓ and Return. (hypothesis) | hypothesis |
| O7 | Minimize the likelihood that a new or changed issue goes unnoticed until someone pings | owner self-report | `marker.shown` | When the window opens after a change in Jira, the developer can see which listed issues are new or changed since the window last closed, with no notification. (hypothesis) | hypothesis |

Signals are local logs only; JiraBar has no telemetry and this design adds none. Post-ship: if a measure does not move, reopen `jobs`, record the failed outcome and that the arrival state was assumed.

## 10. Decisions

### D1: A popover-style window under the status item, with the menu kept for commands
**Context:** the job needs freshness, the selected issue shown in full with its actions, find with focus, and in-place results.
**Decision:** `NSStatusItem` + `NSPopover` hosting SwiftUI; a compact `NSMenu` on secondary click.
**Alternatives rejected:**
- SwiftUI `MenuBarExtra` with `.menuBarExtraStyle(.window)` — its documented topics (checked 2026-12-22) are initializers with an optional `isInserted` binding, which controls presence in the menu bar, not whether the window is open; there is no documented way to open or close the window from code (needed for Esc, closing after "Open in Jira", and the secondary-click menu). It documents no equivalent of `NSStatusBarButton.appearsDisabled` for the dim state, and it would move the app to a SwiftUI `App` lifecycle while `AppDelegate` is the documented coordinator.
- Keep the `NSMenu` and only reorder it — cannot keep a text field focused across rebuilds or expand an item with its own buttons; Apple's guidance for menu bar extras allows a popover when a menu is too limited.
**Consequences:** keeps the owner's status item work (template mark, count title, last-good count); adds one controller type.

### D2: Master list with the first exception pre-selected in a detail
**Status:** superseded by D11 (owner decision OD-V1, revision 4). Kept as the record of revision 3.
**Context:** dealt hand (`object-dossier`, `master-detail-split`, `exception-first`).
**Decision:** the detail opens on the first "Needs you" issue; the list stays visible below.
**Alternatives rejected:** a flat list with inline reasons (loses the complete case that lets the decision happen without the browser).
**Consequences:** row click selects instead of opening; the owner chose this on 2026-12-22 (OD3).

### D3: Rank from Jira's own fields, in the same request
**Decision:** add `priority`, `duedate`, `updated`; decode `statusCategory`; rule in §2.5.
**Alternatives rejected:** a learned or opaque score (unexplainable); per-issue requests (performance constraint).
**Consequences:** ranking sees only fetched issues; the capped notice says so.

### D4: Freshness shown twice, and staleness never hidden
**Decision:** fetch age in the header's status line, Jira change time in the expanded row, a failure inside the budget named quietly, dim status item and a past-tense anchor past budget, "!" when action is needed, no "0" on a first failure. The status item variants are the owner's (OD6, OD7).
**Consequences:** supersedes the first-failure "0" (ledger S-4); a short network drop changes nothing in the menu bar (OD11).

### D5: Cache the last good snapshot
**Decision:** JSON in the app's sandbox container, no credentials, invalidated by a site, query or account change and cleared on sign-out. Owner-approved on 2026-12-22 (OD5).
**Alternatives rejected:** memory-only, as today (P12): no instant render at launch and no honest offline-with-cache state.
**Consequences:** instant render at launch and an honest offline state; one new file, no new Defaults keys; issue summaries persist on disk inside the container (ledger S-18).

### D6: Native material only
**Decision:** system popover and controls carry Liquid Glass; content stays on the system material without custom glass; `borderedProminent` for the one prominent button.
**Alternatives rejected:** `glassEffect` cards or `.glassProminent` buttons inside the popover (glass on glass; Apple advises against glass in the content layer).

### D7: Keyboard function model
**Decision:** focus in find on open; type a key, Return opens; → opens Move as an AppKit menu (`NSMenu.popUp(positioning:at:in:)`), and ↓ then Return commits; Tab follows the visual order; every action has a key path with Keyboard navigation off; activation returns to the previous app on close.
**Consequences:** `NSApp.activate()` before showing the popover is required, and the previous app is recorded first.

### D8: "Needs you" counts only your issues
**Context:** owner decision OD2.
**Decision:** match the assignee against the signed-in identity: Cloud `accountId` from `/myself` (P18), Server `X-AUSERNAME` from the same search (P19).
**Alternatives rejected:** trust the query to return only your issues (A1), which counts teammates' due issues on a team query; rewrite the user's JQL with `assignee = currentUser()`, which changes the list the user configured.
**Consequences:** Cloud adds one `/myself` request at launch and on a credential change; a state for an unknown identity (§2.5).

### D9: A fixed-height detail in a fixed-height window
**Status:** the fixed-height detail is superseded by D11 (OD-V1, revision 4); the fixed-height window stays (§2.1).
**Context:** master-detail-split promises that choosing a row changes only the detail.
**Decision:** E1 reserves its full line budget with a 3-line summary; the popover height is set on open and held while open.
**Alternatives rejected:** height that follows content, which moves the list and the command rail on every selection and can make a double-click land on a different row.
**Consequences:** summaries longer than three lines truncate in the detail, with the full text in the accessibility label and in Jira (ledger S-8).

### D10: Reopen always shows a panel; only a click anchors the popover
**Context:** the status item can be hidden by a notch or a crowded menu bar, and Apple documents no way to detect that (`NSStatusItem.isVisible` stays true; `NSPopover.show` does nothing for a hidden positioning view while `isShown` reports true).
**Decision:** a status item click opens the anchored popover (the click proves the item is on screen); a reopen from Finder or Spotlight always opens the same content in a panel at the top trailing corner of the active screen (§2.1). Spotlight is the keyboard route (A21).
**Alternatives rejected:** a visibility check before anchoring (depends on undocumented behaviour); opening Settings on reopen (does not answer Q1); a global hotkey (deferred, §1).
**Consequences:** one extra container type (`ReopenPanel`) sharing the root view; A21 is verified in phase 1 and on hardware in phase 6, with a contingency in §15.

### D11: The selected row expands in place (revision 4)
**Context:** owner decision OD-V1, after the owner judged the built prototype visually cluttered (references: Things, a calm calendar menu bar popover). It overrides the dealt depth strategy `master-detail-split`; the override is recorded in `STRUCTURE.md` and the hand is not rerolled.
**Decision:** the first "Needs you" row opens selected and expanded under the anchor; the expansion adds four fixed lines (status and Move; the reason in words; the change time; metadata and "Open in Jira") and follows the selection; the window height stays fixed and the list scrolls; scroll compensation keeps the newly selected row's top edge in place (§2.7.9).
**Alternatives rejected:** revision 3's fixed detail panel (the owner's decision); a card or white background for the expansion, `glassEffect`, or dimming the other rows (the owner's do-not list: native popover glass only); expansion only on click or Space as the primary model (one key per issue for keyboard scanning; kept as the phase 1 fallback if held-↓ lurches, A25).
**Consequences:** rows below the expansion move on selection; the expanded summary shows 2 lines, not 3; the two buttons sit inside a list row, so whether Tab reaches them is not documented (A26), and both keep key paths (→, Return) and VoiceOver actions.

### D12: One header replaces the sync rail and the command rail (revision 4)
**Context:** the owner's clutter finding; the target anatomy from design research.
**Decision:** a fixed header: the status line (E3, quiet `.footnote` `.secondary`, the attention line when it matters), the anchor (E10, `.title2` semibold) and one gear menu (C3) holding Refresh, Settings…, Find and the links; C1 appears only when the status line needs a button. No bottom rail.
**Alternatives rejected:** keeping both rails (two chrome bands around the content); a toolbar of icons (more chrome, more hit targets).
**Consequences:** at rest Refresh has no visible button (⌘R and the gear menu); the status line keeps a labelled button whenever the data is stale or a fix is needed; Settings moves one click deeper (⌘, unchanged).

### D13: Type-to-find through the window's key monitor (revision 4)
**Context:** owner decision OD-V2; macOS list type-select (`NSTableView.allowsTypeSelect`, on by default) would otherwise take typed letters first.
**Decision:** extend the existing window-scoped `NSEvent` local monitor: a letter or digit with no ⌘, ⌃ or ⌥ opens find seeded with it and is consumed before dispatch, so the table never sees a printable key (§2.7.10, A24); ⌘F opens an empty field.
**Alternatives rejected:** an always-present field (the owner's decision); SwiftUI `onKeyPress` on the list (not documented to run before the table's own key handling); turning off `allowsTypeSelect` on the table behind SwiftUI's `List` (no documented path to it).
**Consequences:** a composing input method gets its first keystroke as a raw character (⌘F avoids it); the rule is a pure `TypeToFindRule` with tests.

## 11. Supersession ledger (owner's design versus this proposal)

Per the owner's UI ownership rule, every change to existing UI is listed with both versions. Nothing here is applied until the owner picks.

**Owner decisions, 2026-12-22** (owner decision interview, `elicited (owner)`; `FRAME.md` OD1 to OD5):

- **OD1** The status item shows the needs-you count only, and the icon alone when nothing needs you.
- **OD2** "Needs you" = assigned to me AND not done AND (overdue OR due within the next 2 days OR priority High or Highest, or equivalent). Only issues assigned to the signed-in user count.
- **OD3** A row click selects the issue and shows its detail; Return, double-click or "Open in Jira" opens it in the browser.
- **OD4** "New" and "Changed" markers are passive, in the window only: no notifications and no status-item change. ("Changed" replaces "Updated".)
- **OD5** The on-disk snapshot cache is approved: no credentials, inside the sandbox container, cleared on sign-out or account change.
- **OD6** The status item uses the honest variants: the plain mark only when it is verified that nothing needs you; dim while loading with no cache or when the data is stale; "0+" when capped with none qualifying; "!" when the owner must act.
- **OD7** Identity unknown: dimmed while retrying automatically; if it keeps failing, "!" and the window offers a sign-in remedy.
- **OD8** Background offline failures are silent (no notification; the dimmed status item and the window's freshness line carry them). A user-clicked Refresh still always notifies. Automatic recovery when the network returns.
- **OD9** "Due within the next 2 days" = today, tomorrow and the day after, plus overdue.
- **OD10** JiraBar Help opens `https://github.com/mamjed-cms/JiraBar#readme`.
- **OD11, OD12** (final owner decisions) Dim for offline only past the budget; the top priority names are Highest, High, Blocker and Critical.
- **OD-V1 to OD-V3** (owner design decisions, revision 4) The selected row expands in place; type-to-find with no field at rest; no key on collapsed rows.

| ID | Owner's current version | Proposal version | Recommendation | Owner status |
| --- | --- | --- | --- | --- |
| S-1 | Click shows an `NSMenu` of grouped issue rows | Click shows the issue window; the menu remains on secondary click for commands | proposal | pending; OD3 and OD4 assume the window but do not confirm it |
| S-2 | Status item shows the total count ("N", "N+") | Needs-you count, nothing at zero, "N+" kept | proposal | owner chose the proposal (OD1); variants in S-19 |
| S-3 | Row click opens the issue in the browser | Click selects; Return, double-click, "Open in Jira" open | proposal | owner chose the proposal (OD3) |
| S-4 | First-ever failed load shows "0" | Mark dimmed with no number ("!" when the cause needs action); the window states the cause | proposal (avoids a false all-clear, owner brief) | owner chose the proposal (OD6) |
| S-5 | Status groups alphabetical | Grouped by status, ordered by stage (in progress, to do, done), "Needs you" first | proposal | pending |
| S-6 | Transition success posts a notification | Shown in place while the window is open; notification only if closed | proposal | pending |
| S-7 | Manual Refresh failure always posts a notification (`708b3ef`) | Revision 2 proposed: shown in the rail while the window is open; notification only if closed | owner's version | owner kept the current version (OD8): a user-clicked Refresh failure always notifies, offline included; the rail also shows it while the window is open |
| S-8 | Summary cut at 50 characters, full text in a hover tooltip | Rows truncate by width with the freed width (no key, no reason label); the expanded row shows up to 2 lines; full text in the accessibility label and in Jira (revision 3 proposed 3 lines in a fixed detail, superseded by OD-V1) | proposal | pending |
| S-9 | "Preferences…" | "Settings…" (macOS naming since 13) | proposal; see settings ledger | pending |
| S-10 | "Open Search results", "Create issue" as top-level items | In the gear menu | proposal | pending |
| S-11 | `hash` and `project` icons in rows | Kept, in the expanded row's metadata line | unchanged intent | n/a |
| S-12 | "New version available" last | Kept last, in the window, the gear menu (§8 Q12) and the secondary-click menu | unchanged | n/a |
| S-13 | "Refresh" text item in the menu footer | "Refresh" in the gear menu (⌘R); a labelled "Refresh" button in the header's status line only when the data is stale or past its budget; "Refresh" stays a text item in the secondary-click menu | proposal | pending |
| S-14 | "About JiraBar" and "Quit" as top-level footer items | In the gear menu and the secondary-click menu | proposal | pending |
| S-15 | "Quit" | "Quit JiraBar" (macOS menu naming) | proposal | pending |
| S-16 | "Open Search results" | "Open search results" (sentence case) | proposal | pending |
| S-17 | "Transition to..." header item above each row's transitions | Removed; the Move button ("Move to…") and the row context menu ("Move to ▸") name the action | proposal | pending |
| S-18 | Nothing is cached across launches (P12) | The last good snapshot is stored on disk in the sandbox container, with no credentials, cleared on sign-out or account change | proposal | owner approved (OD5) |
| S-19 | OD1 taken literally: the count, or the mark alone | "0+" when capped with none found; dim when not verified current; "!" in place of the count when JiraBar needs action (§2.5a) | proposal | owner chose the proposal (OD6, OD7) |
| S-20 | A failed background refresh posts a notification through `NotificationGate` (deduplicated), offline included | Background offline failures never notify; the status line and, past the budget, the dimmed status item carry them; JiraBar refreshes when the network returns. Other background failures notify as today while the window is closed | owner's decision | owner decided (OD8) |
| S-21 | (new behaviour; no current version) an unrecognised priority name never triggers, and the plain mark can show | An unranked priority on your not-done issue makes the count a lower bound ("0+", "N+") and is named in the all-clear | proposal (applies OD6's "verified" rule) | owner chose the proposal (OD12, §8 Q10) |
| S-22 | Row: summary (50 characters), key, assignee or "Unassigned", issue type (P5) | Row: marker dot, stage symbol, priority mark, summary, trailing due; key, assignee, type and project in the expanded row; the key also in find results | proposal | owner chose the key placement (OD-V3); the rest pending |
| S-23 | (new behaviour; no current version) every issue row always shown | Done-stage sections collapsed on every open, one click or key to expand | proposal | pending |

## 12. Constraints carried forward

| Constraint | Source | Applies to |
| --- | --- | --- |
| Closure-based Alamofire; auth centralised in `JiraClient` | `AGENTS.md` | §6 |
| Secrets in Keychain only; cache holds none | `AGENTS.md`, X3 | §6.4 |
| No new Defaults keys | `AGENTS.md` | §6 |
| Keep sandbox and network-client entitlements; no server entitlement | `AGENTS.md` | all |
| One request per refresh, transitions via `expand`; `/myself` only at launch, on a credential change, and before a refresh while the identity is not known | commit `ff6c4bb`; D8; OD7 | §6.1 |
| Never blank; keep last good content; update notice last; no repeated notifications | owner decisions | §2.7, §3 |
| Status item: needs-you count only, the mark alone only when nothing needs you is verified; dim, "0+" and "!" variants | OD1, OD6, OD7 | §2.5a |
| "Needs you" only for your not-done issues that are overdue, due today, tomorrow or the day after, or top priority | OD2, OD9 | §2.5 |
| Background offline failures never notify; a user-clicked Refresh failure always does; recover on network return | OD8, `708b3ef` | §2.7.3, §2.7.5 |
| JiraBar Help opens the fork's README | OD10 | §2.6, §6.2 |
| Markers passive and in the window only | OD4 | §2.7.6 |
| The selected row expands in place; no find field at rest; no key on collapsed rows | OD-V1, OD-V2, OD-V3 | §2.2, §2.6, §2.7.9, §2.7.10 |
| System popover glass only: no cards, custom content backgrounds, content glass, dimming behind the expansion or per-project colours | OD-V1, D6 | §2.1, §2.3 |
| Cache: no credentials, sandbox container, cleared on sign-out or account change | OD5 | §6.4 |
| Freshness budget never rendered as copy | `STATE-05`, `HON-02` | §4 |

## 13. Build hand-off

**Problem:** When I come out of a task or focus block, I want to see which of my issues needs me now, so I can pick up the right work without opening Jira. (hypothesis)
**Solution:** the status item answers whether to look; the window opens on a one-line verdict and the first issue that needs you, expanded in place with its reason, state and an "Open in Jira" action, at the top of the list it came from.

| ID | When | Performer | Can | So I can | Outcome | Confidence |
| --- | --- | --- | --- | --- | --- | --- |
| JS1 | a focus block ends | J1 | see from the menu bar whether any of their issues needs them | stay focused when nothing does | O5, O1 | hypothesis |
| JS2 | they open the window | J1 | see the first issue that needs them, and why, already selected | open it in one step | O1, O2 | hypothesis |
| JS3 | the data is old or the sync failed | J1 | see its age and the fix before acting | avoid acting on stale data | O3 | hypothesis |
| JS4 | nothing is urgent | J1 | scan their other issues by stage and pick one | choose ordinary work without the browser | O2 | hypothesis |
| JS5 | someone mentions an issue | J1 | type its key or title words and press Return | open it in seconds | O4 | hypothesis |
| JS6 | they finish work | J1 | move the selected issue to a status Jira offers | skip the browser for the update | O6 | hypothesis |

| Slice | Scope | Blocked by |
| --- | --- | --- |
| 1 | Fixtures prototype (domain, summary, previews, fixture launch and snapshot modes; rebuilt to revision 4 by the §7.1 checklist) | nothing; §8 Q9, Q12 and Q13 are built with their recommended answers meanwhile |
| 2 | Pick-the-next-issue slice with real data (JS1 to JS4) | slice 1 and its rendered fresh critique |
| 3 | Find, Move and markers (JS5, JS6, O7) | slice 2 |

**Test seam:** the developer completes "open the issue that needs me first" from a closed window with no browser search.
**Out of scope:** issue editing beyond transitions, comments, in-app issue creation, notifications for changes, widgets, multiple accounts, history.

## 14. Limitations

- Specification only: no render of revision 4 exists yet, so visual, contrast, responsive and render accessibility gates are **blocked**, not passed. Snapshot-mode renders (§7.1) are drawn offscreen on `windowBackgroundColor`, not on the popover's Liquid Glass over a wallpaper, and include no popover chrome, menus, status item or motion; gates that depend on those stay blocked until a live capture exists.
- Type-to-find: the window key monitor is documented to see events before dispatch, and not during menu tracking (A24); with a composing input method the first keystroke arrives as a raw character. Whether Tab reaches buttons inside a SwiftUI list row is not documented (A26). Whether the expansion reads as calm under held arrows is a judgement for the phase 1 recording (A25).
- System red as small text is likely to fall under 4.5:1 on the light popover material; §8 Q13 holds the owner's choice if the phase 1 measurement fails.
- SF Symbol names are from memory and must be checked in the SF Symbols app (including `circle.fill` for the marker dot, `chevron.up.2`, `gearshape` and `person.crop.circle.badge.questionmark`). Revision 4 checked on developer.apple.com, 2026-12-22: `NSEvent.addLocalMonitorForEvents(matching:handler:)` (macOS 10.6; "receives copies of events the system posts to this app prior to their dispatch"; "will not be called for events that are consumed by nested event-tracking loops such as control tracking, menu tracking, or window dragging"), `NSTableView.allowsTypeSelect` (macOS 10.5; default true; "Set it to false if you want to disable selecting rows by typing"), `selectionDisabled(_:)` (macOS 14.0), `Section(isExpanded:content:header:)` (macOS 14.0), `safeAreaBar(edge:alignment:spacing:content:)` with a `VerticalEdge` (macOS 26.0; "it extends the edge effect of any scroll views affected by the inset safe area") and `NSColor.selectedContentBackgroundColor` (macOS 10.14). Revision 3 checked on developer.apple.com, 2026-12-22: `NSStatusItem.isVisible` ("returns true even if the status item is temporarily hidden due to insufficient space in the menu bar"), `applicationShouldHandleReopen(_:hasVisibleWindows:)` (sent when "the Finder reactivates an already running application because someone double-clicked it again or used the dock"; Spotlight is not mentioned, hence A21), `NSPopover.show(relativeTo:of:preferredEdge:)` ("If the positioning view is not visible, this method does nothing"), `NSPopover.isShown` (shown "from the point when show(relativeTo:of:preferredEdge:) is invoked"), `NSScreen.main`, `NSScreen.visibleFrame`, `NSPanel.isFloatingPanel`, `NSWindow.hidesOnDeactivate` (true by default for `NSPanel`), `NSWindowDelegate.windowDidResignKey(_:)`, `NSVisualEffectView.Material.popover`, `NWPathMonitor` with `pathUpdateHandler`, `start(queue:)` and `NWPath.Status.satisfied` (macOS 10.14), and `ProcessInfo.arguments`. Whether `NWPathMonitor` reports a usable path before DNS works is not documented (A22). Revision 2 checked `NSMenu.popUp(positioning:at:in:)`, `NSRunningApplication.activate(from:options:)`, `NSApplication.hide(_:)`, `NSWorkspace.frontmostApplication`, `NSApplication.isFullKeyboardAccessEnabled`, `popoverDidClose(_:)` and the `NSCalendarDayChanged`, `NSSystemClockDidChange` and `NSSystemTimeZoneDidChange` notifications. Whether macOS grants the activation hand-back every time (A19), and whether a key-opened menu pre-highlights an item (A20), is not documented.
- Jira facts P17 to P19 were read from Atlassian's published OpenAPI specifications on 2026-12-22 (Cloud platform REST v2 and v3; Jira Software Data Center 12.0.0); P20 (`GET /rest/api/2/myself`) from the Data Center REST v11002 reference on developer.atlassian.com, 2026-12-22. Older Server releases are assumed to match (A17) until a fixture capture confirms it. A 403 answering a transition POST is not documented for Cloud or Data Center; this specification treats it as sign-in rejected on Server (as P16 does for searches) and as "not accepted" on Cloud.
- Row and expansion sizes in §2.2 and §2.3 are estimates from the declared type roles, not measurements.
- The job record is a hypothesis from owner interviews; every acceptance check above is labelled hypothesis.
- Cloud search responses carry no total, so Cloud capped copy cannot show a number (A13 in the settings frame).
- Priority names outside the default schemes never trigger "Needs you"; they make the count a lower bound and are named in the all-clear (A5, §8 Q10).
- Self-edits are told apart from others' edits only for issues opened or moved from JiraBar, and only until the window next opens (§2.7.6); anything else needs per-issue changelog requests, which the performance constraint rules out. A colleague's edit to an issue the developer just opened in Jira is not marked either.
- Collapsed "Needs you" rows show no status name and no row shows the key (§2.2 trade-offs); the stage symbol, the accessibility label and the expanded row carry them.

## 15. Revision record

### Revision 4, 2026-12-22

Sources: the owner design decisions OD-V1 to OD-V3 (`elicited (owner)`, 2026-12-22; `FRAME.md`), given after the owner judged the built phase 1 prototype visually cluttered and named Things and a calm calendar menu bar popover as references, plus a target anatomy from design research, adapted here to this specification's rules and states. No review fed this revision. Ids are stable: no `Q#`, `E#`, `A#`, `D#`, `S-#`, `OD#` or fixture name was renumbered or renamed; C2 is retired, not reused; E10, A12, A24 to A26, D11 to D13, S-22, S-23, §2.7.9 to §2.7.11, §8 Q12 and Q13 are new. The owner decision overrides the dealt depth strategy (`master-detail-split`) and part of the direction; the override is recorded in `STRUCTURE.md` and the hand is not rerolled. The contract changes (thesis, zone A gains E10, P1 gains E10, P4 names, the Find action, deletions). This record lists what changed; it is not evidence that any change works.

| Id | Change | Sections |
| --- | --- | --- |
| OD-V1 | The fixed-height detail panel is removed; the selected row expands in place by four fixed lines (status and Move; the reason in words; the change time; metadata and "Open in Jira"), the summary capped at 2 lines; the first "Needs you" row opens expanded; the expansion follows ↑↓ with scroll compensation, and a click-or-Space fallback if held-↓ lurches; the window reserves one expansion's height and stays fixed; the system popover glass only, with no cards, custom backgrounds, content glass, dimming or per-project colours | §1, §2.1, §2.2, §2.3, §2.7.2, §2.7.4, §2.7.9, §3, §4.3, §5, §6.3, §6.4, §7.1, §10 D2, D9, D11, §11 S-8, S-11, §12, §13; FRAME OD-V1, A7, A11, A25, A26; STRUCTURE hand override, E1, zone map |
| OD-V2 | No find field at rest; a letter or digit (digits so type-select never sees a printable key) or ⌘F opens it in the anchor's place, seeded with the typed character; Esc clears it, closes it and restores the anchor and the selection; the window key monitor intercepts before the list's type-select; pure `TypeToFindRule`; initial focus moves from the find field to the list; "Find" in the gear menu | §2.2, §2.4, §2.6, §2.7.7, §2.7.10, §3, §4.3, §5, §6.4, §7.1, §10 D13, §14; FRAME OD-V2, Q5, A24; STRUCTURE E5, A12 |
| OD-V3 | No key on collapsed rows; the key shows in E1 line 4 and trails each row in find results; the row's accessibility label now carries the key and the reason | §2.2, §4.4, §5 A11Y-05, §7.1, §11 S-22; FRAME OD-V3 |
| — | One header replaces the sync rail and the command rail: the status line (E3), the anchor (E10, new) in `.title2` semibold, and one gear menu (C3: Refresh, Settings…, Find, Open search results, Create issue, JiraBar Help, About JiraBar, Quit JiraBar, then the update notice last, §8 Q12); C1 shows only in attention states or as refresh progress; C2 retired; the "Updating…" text removed (progress only); the header is a `safeAreaBar(edge: .top)` | §2.1, §2.2, §2.3, §2.6, §3, §4.2, §4.4, §6.4, §7.1, §10 D12, §11 S-10, S-12, S-13, S-14; STRUCTURE C1 to C3 |
| — | Anchor and statement placement for every §3 state: counts ("2 need you", "At least 2 need you"), the all-clear variants and every statement headline move to the anchor, their body and buttons to a statement block at the top of the list region; the anchor follows the status item variant and turns to the past tense past the budget; "Select an issue to see its details." deleted | §2.5, §2.5a, §3, §4.3, §5 A11Y-11, §6.3 |
| — | Rows: a leading marker gutter with one dot for both markers, the stage symbol, a `chevron.up.2` priority mark on top-priority rows, the summary with the freed width, a trailing due ("Today", "Thu", "2d late"), red only when overdue on an unselected "Needs you" row; the reason label leaves the row; no separators | §2.2, §2.3, §4.4, §5 A11Y-03; STRUCTURE E6, E8 |
| — | Sections: bold title and faint count, no symbol, no boxes; the capped qualifier leaves the "Needs you" title; done-stage sections collapsed on every open, with keys and a selection rule | §2.2, §2.6, §2.7.11, §3, §4.4, §6.2 `SelectionPolicy`, §11 S-23 |
| — | Move outcomes render inside the expanded row's fixed lines (line 1 for pending and success, lines 2 and 3 for failures), so the expansion never grows; when they clear | §2.7.4, §3, §4.3 |
| — | Keyboard and focus re-derived: initial focus in the list; Tab order list → Move → Open in Jira → capped link → update row → C1 → gear → find field → statement buttons, wrapping; key paths with Keyboard navigation off for every action, find and the done-stage disclosure | §2.6, §5 A11Y-07; STRUCTURE layout plan |
| OD-Q7 | Consistency with `PRODUCT.md` (the settings surface's owner decision): an empty query is not "unconfigured" and "a query" is no longer a missing part | §3 Unconfigured, §4.3 |
| — | §7.1 rewritten for the rebuild: snapshot mode `-JiraBarSnapshot <dir>`, a 12-step rebuild checklist, the revision 4 file set, new pure tests (`RowDueLabel`, `TypeToFindRule`), two new fixtures (`doneExpanded`, `moveSucceededIntoDone`), `detailOneLine`/`detailSixLine` repurposed for the expansion height, renders from snapshot mode with live capture optional, new exit checks for typing, expansion motion and red contrast | §7, §7.1, §13 |
| — | Stale references fixed while re-deriving: D4 no longer says §8 Q11 is open (OD11 resolved it) | §10 D4 |

**F1 checks that still hold.** Revision 2's review F1 (move failures by class, each with its remedy): every class keeps its copy and remedy, now inside the expanded row. Revision 1's review F1 (keyboard): Tab follows the visual order; every action has a key path with Keyboard navigation off; the gear menu keeps ⇧⌘M (formerly More); Return activates the statement's default button; activation is handed back on close.

**Fix during build** (revision 4 additions; revision 3's list below still applies, with "More" read as the gear menu):

9. **Expansion model (A25).** Flip `ExpansionMode` to the fallback if the held-↓ recording lurches; show the owner both recordings (§7.1 exit check 6).
10. **Tab into the expansion (A26).** Record whether Tab reaches "Move to…" and "Open in Jira"; if not, keep the documented order without them (§2.6).
11. **Red due contrast (§8 Q13).** Measure; on a fail, bring both versions to the owner.
12. **Live capture.** If the owner grants Screen Recording permission, capture the material, menus, panel and status item close-ups (§7.1 exit check 5b) to unblock the gates snapshot renders cannot answer.

### Revision 3, 2026-12-22

Sources: the review of revision 2 (`REVIEW.r2.json`, a byte copy of `REVIEW.json` taken before this revision; both now marked stale; REVISE 88/140; finding ids F1 to F21) and the second owner decision interview (OD6 to OD10, `elicited (owner)`). Ids are stable: no `Q#`, `E#`, `A#`, `D#`, `S-#` or `OD#` was renumbered; states that were split keep their old name in this table. The contract is unchanged. This record lists what changed; it is not evidence that any change works.

| Id | Severity | Change | Sections |
| --- | --- | --- | --- |
| F1 | S1 | Move failures split by class, each with its cause and remedy: sign-in rejected (401, Server 403), conflicting change (409), not accepted (400 without field errors, Data Center 500, Cloud 403, other), not found (404, "Open in Jira to check"), offline ("Move it again when you're connected"), and a new lost-contact class for timeouts after the request may have reached Jira; one fixture per class | §3 Move rows, §4.3, §6.2 `MoveOutcome`, §7.1, §14 |
| F2 | S2 | Recognised versus unranked priority names; an unranked priority on your issue makes the count a lower bound and is named in the all-clear; scope line names `{topPriorities}` instead of "top priority"; `unrankedPriority` fixture; owner question | §2.5, §2.5a, §3, §4.1, §4.3, §6.2, §7.1, §8 Q10, §11 S-21, §14; FRAME A5 |
| F3 | S2 | A context-menu Move selects its row first, so pending and outcome show in the detail; `moveFromContextMenuFailed` fixture | §2.6, §2.7.4, §3, §7.1; STRUCTURE A10 |
| F4 | S2 | Identity sources in order (cached digest, Cloud `/myself`, Server header, configured username, Server `/rest/api/2/myself`), a pure `IdentityPolicy` with the retry and escalation rule (3 counted failures; only failures beside a successful search count; Server 401 escalates at once), launch order, digest in the cache, the account-not-confirmed state and its Settings remedy; fixtures per case | §2.5, §2.5a, §3, §4.1 to §4.3, §6.1, §6.2, §6.4, §7.1; FRAME A9, A17, A23; PRODUCT P20; settings §2.2, §3 |
| F5 | S2 | Reopen from Finder or Spotlight always opens a reopen panel at the top trailing corner of the active screen, never depending on `isVisible`; Spotlight is the keyboard route; new decision D10; keyboard run and hardware checks | §2.1, §2.6, §3, §5 A11Y-07, §6.4, §7, §7.1, §10 D10, §14; FRAME A21; STRUCTURE layout plan |
| F6 | S3 | One precedence: failures inside the budget are named quietly and undimmed; past the budget they escalate and dim; "failed once" replaced by "failed within budget" and "failed past budget"; "Unavailable, no cache" shows "!" for action-needed causes and hides the rail | §1, §2.5a, §3, §4.1, §4.2, §10 D4 |
| F7 | S3 | `SelectionPolicy`: next row in list order, else previous, else none and the default; all-clear never appears as a fallback; fixture | §2.7.2, §3, §6.2, §7.1; FRAME A11 |
| F8 | S3 | Outside "Needs you" a reason is plain secondary text with no symbol or red; in the detail it moves to the facts line with the assignee | §2.2, §2.3, §2.5, §4.3, §4.4 |
| F9 | S3 | Capped: qualified "Needs you" header and " · first {n} shown" on the fresh rail line | §3, §4.2, §4.4 |
| F10 | S3 | Issues opened or moved from JiraBar are re-baselined when the window next opens; limitation recorded | §2.7.6, §6.2 `ChangeLedger`, §7.1, §14 |
| F11 | S3 | Recorded the width trade-off (no status name on "Needs you" rows) and corrected the STRUCTURE IA-05 claim; status name added to the row's accessibility label | §2.2, §5, §14; STRUCTURE IA-05 |
| F12 | S3 | Row accessibility label: key, summary, status, marker; value = reason | §5 A11Y-05 |
| F13 | S3 | `ConnectivityMonitor` (`NWPathMonitor`): wake refresh waits for a satisfied path, refresh on network return, one delayed retry; background offline failures silent (OD8) | §2.7.3, §2.7.5, §6.4, §7, §11 S-7, S-20; FRAME A22 |
| F14 | S4 | "Moved to {status}" names the refreshed issue's status | §2.7.4, §3, §4 |
| F15 | S4 | Sketch reads "Overdue by 1 day"; the sketch's today stated | §2.2 |
| F16 | S4 | Reason line shows every reason, strongest first; facts line omits a priority already shown | §2.2, §4.3, §6.2 |
| F17 | S4 | Move help and hint "Move to… (→)"; key equivalents on the More and secondary-click menus; README keyboard section deferred to build | §2.1, §2.6, §4.4, §5 |
| F18 | S4 | Find rule (b) only for a project key present in the snapshot; new rule (d); "utf-8" fixture | §2.7.7, §3, §6.2, §7.1 |
| F19 | S4 | Row reason and key share `.callout`, first-baseline aligned; facts and metadata lines `.callout` with the same key style as rows; row width budget re-split | §2.2, §2.3 |
| F20 | S4 | "Changed" marker glyph `circle.fill` (small dot) instead of `pencil.circle` | §2.2 sketch, §2.3, §14 |
| F21 | S4 | Find stays enabled while loading (keys open with no request); every statement names one prominent default button ("Try again" for unreachable; "Open Settings" for account not confirmed) | §2.6, §2.7.7, §3, §4.3, §4.4 |
| OD6 | owner | Honest status item variants adopted; §8 Q6 resolved; pending language removed | §1, §2.5a, §3, §6.3, §8, §11 S-4, S-19, §12; FRAME OD6 |
| OD7 | owner | Identity unknown: dim while retrying, then "!" and a sign-in remedy; retry policy | §2.5, §2.5a, §3, §4; FRAME OD7 |
| OD8 | owner | Background offline failures silent; user-clicked Refresh always notifies; automatic recovery on network return | §2.7.3, §2.7.5, §4.3 offline copy, §11 S-7, S-20, §12; FRAME OD8 |
| OD9 | owner | 2-day window confirmed; §8 Q8 resolved | §2.5, §8, §12; FRAME OD9, A18 |
| OD10 | owner | Help opens the fork's README; §8 Q7 resolved; A11 built | §2.6, §4.4, §6.2 `Route`, §8, §12; FRAME OD10; STRUCTURE A11; settings §2.1 |
| — | — | Phase 1 prototype brief: launch arguments, fixture catalogue, files, pure logic and tests, exit checks including live-desktop screenshots after Screen Recording permission | §7, §7.1, §6.2, §6.3, §13 |

**Fix during build** (larger than a local spec edit, or needing a build to answer):

1. **A21 contingency.** If Spotlight or `open -a` does not deliver the reopen event (phase 1 check 8), add a documented keyboard route before phase 3, for example an App Intent that opens the window, which Spotlight and Shortcuts can run; verify the chosen API on developer.apple.com first.
2. **README keyboard section (F17).** Add the §2.6 keyboard map to the README that JiraBar Help opens (OD10); a repository change outside this specification pass.
3. **Status name on "Needs you" rows (F11).** After the `longStrings` capture measures the real row budget, add the status name as a trailing `.callout` `.secondary` item if it fits without pushing the summary under 128 pt; otherwise keep the recorded trade-off.
4. **Dim versus plain mark (A11Y-03).** If the grayscale close-ups (phase 1 check 7) do not separate them, bring both versions to the owner before adding any shape to the status item.
5. **Connectivity timings (F13).** The 60 s wake wait, 2 s coalescing and 15 s retry are starting values; tune them in the phase 6 sleep, wake and Wi-Fi runs.
6. **Transition 403 classification (F1).** Capture a real 403 on a transition POST for Cloud and Server in phase 6 and confirm the class (§14).
7. **SF Symbol names.** Check every name in §2.3 in the SF Symbols app, including the new `circle.fill` and `person.crop.circle.badge.questionmark`.
8. **Settings username for a token (F4).** Build the optional Username field for a Server personal access token with the settings surface (phase 4, `.considered/settings/DESIGN.md` §2.2).

### Revision 2, 2026-12-22

Revision 2, 2026-12-22. Sources: owner decision interview (OD1 to OD5) and the review of revision 1 (`REVIEW.r1.json`, stale; finding ids F1 to F19). This record lists what changed; it is not evidence that any change works.

| Section | Change | Source |
| --- | --- | --- |
| §2.6, §2.1, §5, §7 | Focus order rewritten to the visual order; key paths with Keyboard navigation off; ⇧⌘M for More; Return activates statement buttons; activation hand-back on close; keyboard run on and off | F1 |
| §2.7.7, §3, §4.3, §6.2 | Find selection rule; unlisted key offered beside prefix matches; no-match clears the selection; restore on clear | F2 |
| §2.7.2, §2.7.4, §3, §4.2, §6.2 to §6.4 | Move outcomes kept by issue key; "left the list" and "refresh failed" outcomes and fixtures | F3 |
| §1, §2.5a, §3, §4.1, §6.3, §8 Q6, §8 Q9 | "0+" for a capped set with none found; dim while loading without cache; both versions recorded against OD1 | F4, OD1 |
| §2.5, §3, §6.1, §6.2, D8, PRODUCT P18 and P19 | Count only issues assigned to the signed-in user; identity match; identity-unknown state; sketch shows an assigned issue | F5, OD2 |
| §2.1, §2.2, §2.3, §5, §7, D9, ledger S-8 | Fixed-height detail with a 3-line summary; window height held while open; row-position fixture pair | F6 |
| §2.2, §2.3, §2.7.6, §4.3, §4.4 | Marker "Updated" renamed "Changed" | F7, OD4 |
| §2.7.4, §3, §4, §5, §6.1, PRODUCT P17 | Pending and failure copy uses the transition's target status | F8 |
| §2.7.8, §6.4, §7 | Re-rank on day, clock and time-zone changes | F9 |
| §3, §4, PRODUCT P17 | Credential named per auth type; neutral Server 403; 404 copy from Jira's documented meaning, other codes neutral; offline copy no longer promises a reload | F10 |
| §2.1, §2.2, §2.6, §4.4, §8 Q7 | "JiraBar Help" in More and the secondary-click menu; destination asked of the owner | F11 |
| §1, §2.5a, §3, §6.2 | Placeholder Server host counts as missing; unconfigured shows "!" | F12 |
| §3, §6.3 | Precedence of sync conditions and status item variants; combination fixtures | F13 |
| §8 Q5, §11 (S-13 to S-19), D5, §6.4 | Ledger completed; cache recorded as owner-approved and cleared on sign-out or account change | F14, OD5 |
| §2.6, §2.4, §9 O6, D7 | Move as an AppKit menu via `popUp(positioning:at:in:)`; ↓ required before Return | F15 |
| §2.2, §2.3, §3, §4.4, §6.3 | Row width budget, short row reasons, marker symbols, `longStrings` fixture | F16 |
| §2.2, §3, §4 | "Open search results" on the capped notice; every Settings remedy reads "Open Settings" | F17 |
| §2.7.6 | Baseline reference corrected to A9 | F18 |
| §2.3, §7 | Held-arrow fade check in Phase 1 | F19 |
| §2.5, §8 Q1 to Q5, §9 O7, §10 D2, §11, §12, §13 | Owner decisions recorded; open questions resolved; "due within the next 2 days" reading recorded (A18, §8 Q8) | OD1 to OD5 |
