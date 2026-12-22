# Design: status item and issue window

**Surface id:** `menu-bar-popover`
**Status:** draft (specification only), revision 3
**Review status:** stale. The review of revision 2 (2026-12-22, REVISE 88/140; kept as `REVIEW.r2.json`, and the current `REVIEW.json`, both marked stale) does not grade this revision; nor does the review of revision 1 (`REVIEW.r1.json`, REDESIGN 93/140, stale). `REVIEW-PACKET.md` is re-frozen for a rendered follow-up critique once the phase 1 screenshots exist (§7.1); that critique writes `REVIEW.json`.
**Updated:** 2026-12-22 (revision 3: review fixes F1 to F21 of the revision 2 review, owner decisions OD6 to OD10, phase 1 prototype brief; change record in §15)
**Supersedes:** revision 2 of this file; the `NSMenu` built in `AppDelegate.makeMenuItems` (feature/modernize at `708b3ef`)
**Chain:** `.considered/PRODUCT.md` → `.considered/JOBS.md` (hypothesis, 6/12) → `FRAME.md` → `STRUCTURE.md` → `CONTRACT.md` (sidecar) → this file
**Hand:** `object-dossier`, `master-detail-split`, `exception-first`, `bloomberg-terminal-1990s`, `cns-94nz884v/0` (skeleton only; native appearance pinned by the owner brief)

Facts versus assumptions: behaviour marked with a `P#` or `R#` id traces to `PRODUCT.md`. Behaviour marked `A#` is a design assumption from `FRAME.md`. Behaviour marked `OD#` is an owner decision of 2026-12-22 (`FRAME.md`, `elicited (owner)`; OD1 to OD10). Review finding ids `F#` in this revision refer to the review of revision 2 (`REVIEW.r2.json`). Nothing here traces to the job record as a fact (`JOB-12`); the record only orders what is shown. Sample values (keys, summaries, counts, names, site names) are illustrative instances of the Jira schema, not product claims.

---

## 1. Design contract (owner brief fields)

| Field | Contract |
| --- | --- |
| Primary situation | Coming out of a task or focus block; also after a ping and at start of day (hypothesis, `JOBS.md` E1). The Mac is in use, another app is frontmost, the menu bar is visible. |
| Glance question (smallest surface, no click) | "Does anything need me right now?" answered by the status item: the Jira mark plus the number of your issues that need you (§2.5), and the mark alone only when it is verified that nothing needs you (OD1, OD6). When that number cannot be trusted or JiraBar needs action, the status item changes as §2.5a specifies: dim, "0+" or "!" (OD6, OD7). |
| Window question | "Which issue needs me first, and why?" answered by the selected-issue detail, which opens pre-selected on the first issue that needs you. |
| Primary action | **Open in Jira**: opens the selected issue's Jira page (P6). Return key, double-click on a row, or the prominent button in the detail; a single click only selects (OD3). With nothing selected, the button is absent and the detail holds a statement; Return then activates the statement's default (prominent) button, if it has one. |
| Detail destination | `<site>/browse/<KEY>` in the default browser (P6). The window closes and the browser takes activation; the snapshot, cache and selection rules are untouched, so reopening shows the same list re-anchored on the first exception (A11). An unlisted key typed in the find field opens the same destination without a request. |
| Freshness promise | Source: one Jira search per refresh (P1). Two times are kept apart (R1): **last successful fetch** (local clock, shown in the sync rail as "Updated 2 min ago") and **last changed in Jira** per issue (`updated`, shown in the detail as "Changed in Jira 3 h ago"). Maximum age before misleading: twice the refresh interval, never under 10 minutes (A6; never rendered as a number or promise). Inside it, a failed refresh is named quietly ("Offline · updated 3 min ago") and the status item is unchanged. Past it the rail switches to "Last updated 25 min ago" (or the failure's cause) with a symbol and a labelled Refresh button, and the status item dims (§2.5a, OD6). The window never says "up to date" or "all caught up". |
| Platform scope | Ships: status item and issue window, macOS 26.0+, any display that shows the menu bar, light and dark, any accent colour. Settings window ships as its own surface (`.considered/settings/DESIGN.md`). Deferred: widget, notifications for changes, global hotkey, a detached keep-open panel (the reopen panel of §2.1 closes like the popover and is not that), About redesign (About opens the existing window unchanged). Not applicable: Live Activities (no menu bar equivalent; no bounded event in the job). |
| State inventory | preview (fixture launch), unconfigured, loading (first, no cache), fresh with exceptions, fresh all-clear, unranked priority, capped with none needing you, empty query, refreshing with cache, failed within budget (offline, unreachable, server error, unreadable), stale, failed past budget, unavailable without cache, sign-in rejected, query rejected, invalid site, identity checking, account not confirmed, capped, find match, find no match, unlisted key, move pending, move succeeded (still listed, left the list, refresh failed), move failed (needs fields, sign-in rejected, conflicting change, not accepted, not found, offline, lost contact), issue gone between refreshes, opened as a panel (reopen), long strings, very many, null fields. Matrix and precedence in §3. |

---

## 2. Layout specification

### 2.1 Containers

| Piece | Specification |
| --- | --- |
| Status item | `NSStatusItem` (variable length) as today. Button image: template `mark-gradient-white-jira`, 18 × 18 pt (unchanged). Title: attributed string in `NSFont.monospacedDigitSystemFont(ofSize:weight:)` at the menu bar font size, so "9" to "10" does not shift neighbours. No `statusItem.menu`; the button sends its action on left and right mouse up. Content per §2.5a. |
| Primary click | toggles the issue window: `NSPopover`, `behavior = .transient`, `animates = true`, `contentViewController = NSHostingController(rootView: PopoverRootView(…))` with `sizingOptions = [.preferredContentSize]`. Before showing it, record `NSWorkspace.shared.frontmostApplication` as the previous app, then call `NSApp.activate()` so the find field receives keystrokes, then `show(relativeTo: button.bounds, of: button, preferredEdge: .minY)`. |
| Close and activation hand-back | The window (popover or reopen panel) closes on Esc (find empty), a second status item click, a click outside (`.transient`; for the panel, `windowDidResignKey(_:)`), a browser route (Open in Jira, Open search results, Create issue, JiraBar Help) or a window route (Settings, About). In `popoverDidClose(_:)`: after a browser or window route, do nothing; the browser or the JiraBar window takes activation. Otherwise, if JiraBar is still the active app, call `previousApp.activate(from: NSRunningApplication.current, options: [])` (macOS 14+; Apple documents it as a request the system may refuse). If no previous app was recorded, it has quit, or the call returns false, call `NSApp.hide(nil)` (Apple: "Hides all the receiver's windows, and the next app in line is activated"), but only when no Settings or About window is open. A click outside on another app needs no hand-back: that app activates itself (A19). |
| Secondary click or Control-click | compact `NSMenu`: Refresh (⌘R) · Settings… (⌘,) · separator · JiraBar Help (⌘?) · About JiraBar · Quit JiraBar (⌘Q) · New version available (last, only when present). Each item's `keyEquivalent` is set, so the menu shows the keys the window uses. This keeps Apple's "menu bar extra shows a menu" guidance for the short command list (owner brief: "MenuBarExtra menu for short command lists"). |
| Material | The system popover background, which adopts Liquid Glass on macOS 26 automatically (Apple: "standard components like bars, sheets, popovers, and controls automatically adopt this material"). No custom background, no `glassEffect(_:in:)` on rows, detail or sections (Apple: "Don't use Liquid Glass in the content layer"). No glass button styles inside the popover (glass on glass). Reduce Transparency and Increase Contrast are handled by the system popover. |
| Size | 380 pt wide. The height is computed when the window opens: content height up to `min(620 pt, visible screen height − 80 pt)` (A7). It then stays fixed while the window is open: selection changes, find filtering, refreshes and move results never resize it; the list area keeps its height and scrolls, or shows empty space below its last row. The height is recomputed only on open, or when the window switches between showing issues and a no-list state (unconfigured, empty query, unavailable without cache), and that change animates with the popover (Apple: provide a smooth transition when changing the size of a popover). |
| Re-open from Finder or Spotlight | `applicationShouldHandleReopen(_:hasVisibleWindows:)` always shows the issue window as a **reopen panel** and returns `false`; it never anchors to the status item and never checks whether the item is visible. Why: Apple documents that `NSStatusItem.isVisible` "returns true even if the status item is temporarily hidden due to insufficient space in the menu bar", that `NSPopover.show(relativeTo:of:preferredEdge:)` "does nothing" when the positioning view is not visible, and that `isShown` is true from the moment `show` is invoked, so no documented check tells a hidden item from a shown one. A click on the status item proves it is on screen, so only that route anchors the popover. Apple: "Avoid relying on the presence of menu bar extras." This is also the keyboard route to the window (§2.6), assuming Spotlight sends the reopen event (A21). |
| Reopen panel | `NSPanel` with `styleMask [.titled, .closable, .fullSizeContentView]`, `titlebarAppearsTransparent = true`, `titleVisibility = .hidden`, standard window buttons hidden, title "JiraBar" (read by VoiceOver), `isFloatingPanel = false` (it takes keyboard focus), `hidesOnDeactivate = true` (the `NSPanel` default). Content: the same `NSHostingController(rootView: PopoverRootView(…))`, on an `NSVisualEffectView` with material `.popover` ("the material for the background of popover windows"). Position: top trailing corner of `NSScreen.main.visibleFrame` (the screen "containing the window with the keyboard focus"; `visibleFrame` excludes the menu bar, Dock and camera housing), inset 8 pt from the top and trailing edges. Size, content, keyboard map, close routes and activation hand-back are those of the popover. Opening it while the popover is shown closes the popover first; a status item click while the panel is shown closes the panel and opens the popover. |

### 2.2 Zones, tiers and reading order (top to bottom)

```
┌──────────────────────────── 380 pt ────────────────────────────┐
│ E3  sync rail           "Updated 2 min ago"              [↻] C1 │  P1 (quiet when fresh)
├─────────────────────────────────────────────────────────────────┤
│ E1  selected-issue detail (fixed height)                         │  P0
│     E6 ▸ Overdue by 1 day · Highest priority    E8 ▸ Changed     │
│     Fix login redirect loop after SSO timeout (title3, ≤3 lines) │
│     ◐ In Progress   [Move to… ▾] E7                              │
│     Due Mon 21 Dec · Changed in Jira 3 h ago                     │
│     # ABC-123 · (project icon) Your Name · Bug · Web             │
│                                              [ Open in Jira ] A1 │
├─────────────────────────────────────────────────────────────────┤
│ E5  [ 🔍 Find by key or title                              ]     │  P1
│ E4  NEEDS YOU · 2                                                │  P1
│      ◐ Fix login redirect loop…       Overdue  •  ABC-123   ◀sel │
│      ○ Rotate staging certificates    Today       OPS-88         │
│     IN PROGRESS · 1                                              │
│      ◐ Migrate settings to grouped form           ABC-131        │
│     TO DO · 5                                                    │
│      ○ …                                                         │
│ E9  Showing 10 of 23 issues. … [Open search results]             │  P3 (capped only)
├─────────────────────────────────────────────────────────────────┤
│ C2 [⚙]                                                   [⋯] C3 │  P4 command rail
│ C4  New version available                                        │  P4, last, conditional
└─────────────────────────────────────────────────────────────────┘
```

(Section headers render in sentence case; the capitals above only mark headers in this sketch. "Your Name" stands for the assignee's display name. `•` stands for the "Changed" marker symbol. Sample dates assume today is Tuesday 22 December 2026, the fixtures' fixed `now` (§7.1). E9 is drawn for position only; when it shows, the "Needs you" header is qualified as in §4.4.)

| Order | Element | Tier | Spec |
| --- | --- | --- | --- |
| 1 | E3 sync rail | P1 | Height 28 pt, horizontal inset 12 pt. Text `.footnote`, `.secondary`, `.monospacedDigit()`. Trailing C1 refresh: borderless icon button `arrow.clockwise`, 24 × 24 pt hit area, ⌘R. Attention variant (stale, failed, action needed): leading SF Symbol, text `.primary` semibold, and C1 grows a text label ("Refresh") or is replaced by the state's fix button ("Open Settings"). Shows one condition at a time (§3 precedence) and the transient move outcomes of §3. Never scrolls. |
| 2 | E1 selected-issue detail | P0 | **Fixed height.** The block always reserves its whole line budget, whatever it holds: reason line, 3 summary lines, status line, facts line, metadata line, button row. Statements (all-clear variants, empty, unconfigured, unavailable, identity checking, account not confirmed, find no match, still loading, unlisted key) render top-aligned inside the same height. Inset 12 pt; 4 pt between lines inside a group, 8 pt between groups (proximity ratio 0.5, `HIER-07`); 12 pt whitespace above and below the block. Reason line (E6, E8) `.subheadline` semibold with symbol, **only for an issue that needs you**: every reason that applies, strongest first, joined by " · " (at most two: one due reason and the priority reason), then the marker word. Summary `.title3` semibold, up to 3 lines, tail truncation; full text in the accessibility label and in Jira. Status line: stage symbol plus status name `.callout`, then E7 Move button. Facts line `.callout` `.secondary` `.monospacedDigit()`; it omits the priority when the reason line already shows it. For an issue that has a reason but does not need you (assigned to someone else, unassigned, or identity unknown), the reason line is empty and the reason leads the facts line in plain `.secondary` text with the assignee: "Overdue by 2 days · assigned to {name}", "Due today · unassigned" (the marker word, if any, still shows in the reason line). The same holds while the identity is not known. Metadata line `.callout` `.secondary`: `hash` asset + key in `.monospaced()` (the same key style as rows), `project` asset + assignee or "Unassigned", type, project (owner-restored icons, template-rendered). A1 "Open in Jira" bottom trailing, `.borderedProminent`, `.controlSize(.regular)`, default action (Return). Never scrolls; when content changes only this block cross-fades (§2.3). |
| 3 | E5 find field | P1 | `TextField` with prompt "Find by key or title", rounded border, 12 pt side margins, `magnifyingglass` leading, clear button when non-empty. Holds focus on open (`defaultFocus`/`FocusState`). Selection rule §2.7.7. |
| 4 | E4 issue list | P1 | `List(selection:)`, `.listStyle(.plain)`, hidden scroll background so the popover material shows. Sections in this order: "Needs you", then one section per Jira status name ordered by stage (in progress, to do, done, unknown) and by name within a stage. Header: stage symbol (or none for "Needs you"), title `.subheadline` semibold `.secondary`, count `.monospacedDigit()`. Rows: one line, minimum 24 pt, inset 12 pt, 4 pt gaps, all items aligned on the first text baseline. Leading stage symbol (14 pt) `.secondary`; summary `.body`, tail truncation, never narrower than 128 pt; then, trailing and in this order: reason label (short form §4.4, `.callout`, at most 76 pt, tail truncation), marker symbol (14 pt, §2.3), key (`.callout.monospaced()` `.secondary`, its own width up to 104 pt, middle truncation beyond; the full key is in the row's accessibility label and the detail). In "Needs you" the reason label carries its reason symbol (§2.3, red only on the overdue symbol); on any other row with a reason it is plain `.secondary` text with no symbol and no red, so issues that do not need you never wear the exception encoding. **Trade-off (recorded):** rows in "Needs you" show no status name; the 322 pt row budget (summary 128 + reason 76 + marker 14 + key 104, after insets, stage symbol and gaps) has no room for one. The stage symbol shows the category, the status name is in the row's accessibility label (§5), and selecting the row shows it in the detail. Widths are estimates from the type roles, not measurements; the `longStrings` fixture verifies them. Selection uses the system highlight. Each issue appears once. |
| 5 | E9 capped notice | P3 | Last row of the list, `.footnote` `.secondary`, trailing link "Open search results" (Route `searchResults`, the same destination as the More menu item). Only when capped. |
| 6 | C2, C3 command rail | P4 | `safeAreaBar(edge: .bottom)` on the list so the scroll edge effect applies. Height 32 pt. C2 `gearshape` borderless icon button ("Settings", ⌘,). C3 borderless icon button `ellipsis.circle` ("More", ⇧⌘M). A click on C3, or ⇧⌘M, builds an AppKit `NSMenu` and shows it below the button with `popUp(positioning: nil, at:in:)`: Open search results · Create issue · divider · JiraBar Help (⌘?) · About JiraBar · divider · Quit JiraBar (⌘Q) · New version available (last, only when present). |
| 7 | C4 update notice | P4 | Row "New version available", `.footnote`, link style, only when a newer release exists (P8). Always the last row (owner decision). |

### 2.3 Tokens (Presentation layer, `DesignTokens`)

| Token | Value | Use |
| --- | --- | --- |
| `space.xs` / `s` / `m` / `l` | 4 / 8 / 12 / 16 pt | only these four (`COMP-03`); at most three vertical values per zone (`COMP-18`) |
| `layout.width` | 380 pt | popover width |
| `layout.maxHeight` | 620 pt | cap before scrolling (A7) |
| `layout.rowMin` | 24 pt | list rows, icon hit areas |
| `layout.summaryLines` | 3 | detail summary cap; E1 reserves all three |
| `layout.rowSummaryMin` / `rowReasonMax` / `rowKeyMax` | 128 / 76 / 104 pt | row width budget (§2.2, order 4) |
| Type roles | `.title3` semibold (detail summary), `.body` (row summary), `.callout` (status, facts and metadata lines; row reasons; keys, monospaced, in rows and the detail alike), `.subheadline` semibold (reason line, section headers), `.footnote` (rails, notices, statement scope lines) | five sizes, two weights, two text colours plus selection (`COMP-02`) |
| Colour roles | `.primary`, `.secondary`, accent (A1 and selection only), `.red` on the overdue symbol only, always beside its text | semantic only; no hex |
| Stage symbols | to do `circle`; in progress `circle.lefthalf.filled`; done `checkmark.circle.fill`; unknown `circle.dashed` | the signature move: Jira's status category drawn as a fill state, readable in monochrome |
| Reason symbols | overdue `calendar.badge.exclamationmark`; due today, due tomorrow and due in 2 days `calendar`; top priority `chevron.up.2` | always followed by text; in "Needs you" rows and the detail reason line only |
| Marker symbols | new `plus.circle`; changed `circle.fill` drawn small (8 pt glyph centred in the 14 pt slot), a dot that reads as state, not as an edit control; `.secondary`; accessibility labels "New" and "Changed" | rows only; the detail reason line uses the words |
| Rail symbols | stale `clock`; offline `wifi.slash`; unreachable, server error, unreadable and query rejected `exclamationmark.triangle`; sign-in rejected `person.crop.circle.badge.exclamationmark`; account not confirmed `person.crop.circle.badge.questionmark`; unconfigured `gearshape` | attention variant only; a failure inside the budget is a quiet text line with no symbol |
| Motion | detail cross-fade 150 ms on selection change; list insert/remove and numeric count transitions use the system default (about 200 ms); nothing else moves. Phase 1 check: hold ↓ through the list; if the fades stack up, selection swaps become immediate and motion stays only on the row re-sort after a move. | Reduce Motion: all immediate |

SF Symbol names must be checked in the SF Symbols app before build (limitation §14).

### 2.4 Signature move (dealt direction, inside the native register)

Keyboard functions, terminal style, with native controls: the window is fully operable as "type, then Return". Typing a key such as `abc-123` and pressing Return opens it whether or not it is in the list; arrows move the selection from inside the find field; → opens the Move menu (the same key that opens a submenu in today's `NSMenu`), and ↓ then Return chooses a transition. Keys render as monospaced codes, counts and times in tabular digits, rows in one dense line. Only the changed row, count or detail animates; rails and headers never do.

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

Order inside "Needs you": strongest reason, then earlier due date, then priority strength, then most recently changed in Jira, then key. The status item count is the number of these issues, from the fetched issues only (A12). An issue that has a reason but does not need you (assigned to someone else, unassigned, or the identity not known) stays in its stage group, shows its reason as plain text on its row and in the detail facts line (§2.2), and stays out of "Needs you" and the count. Done issues show no reason. Markers ("New", "Changed") never make an issue need you.

**Recognised and unranked priority names (A5).** Recognised: the four top names above, and the other default names "Medium", "Low", "Lowest", "Major", "Minor", "Trivial" (not top), case-insensitive. Any other non-empty name is **unranked**. A not-done issue assigned to you with an unranked priority enters "Needs you" only when a due reason applies. Otherwise it stays in its stage group, and the count becomes a lower bound: the status item shows "N+" or "0+" (§2.5a), the all-clear heading reads "Nothing found that needs you" with a line naming the unranked priority (§4.3), and the detail facts line reads "{name} priority · not ranked by JiraBar". JiraBar therefore never states an all-clear it cannot verify on a custom scheme. Which custom names should count is an owner question (§8 Q10). In copy, `{topPriorities}` names the scheme in use: "Highest or High priority" when the fetched issues use a Cloud default name, "Blocker or Critical priority" when they use a Server default name, otherwise "Highest, High, Blocker or Critical priority".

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
2. **Checking.** No source has answered, and fewer than 3 probe failures have been counted. "Needs you" is omitted and issues are listed by stage; the status item dims with no count (OD7); the detail holds the checking statement with "Try again" (§4.3). The probe re-runs before each refresh (timer, wake, network return, Refresh, Try again); there is no extra timer.
3. **Not confirmed.** 3 consecutive counted probe failures, or at once when a Server answers `GET /rest/api/2/myself` with 401 while its search succeeds (the server does not report the user for this token; P19 source comment). The status item shows "!" (OD7); the sync rail shows the action-needed line with "Open Settings" (focused on the sign-in, and on a Server personal access token on the username field, `.considered/settings/DESIGN.md` §3); the detail statement offers "Open Settings" (prominent, default) and "Try again". Probing continues before each refresh, except after a Server 401, which re-probes only on Try again or a site or credential change.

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

Precedence when several hold: needs action > dim > count; "+" applies to whichever count shows. "0" alone never shows. The accessibility label (§4.1) states the condition. Phase 1 checks that the dim variant reads apart from the plain mark in a grayscale capture (A11Y-03); if it does not, the owner is asked before any shape is added, because the status item design is the owner's.

### 2.6 Keyboard map

| Key | Effect |
| --- | --- |
| click status item | open or close the window; focus lands in the find field (also while loading without cache, §2.7.7) |
| ⌘Space, type "JiraBar", Return (Spotlight); or double-click JiraBar in Finder | open the window as the reopen panel at the top trailing corner of the active screen (§2.1), focus in the find field. The keyboard route to the window, whether or not the menu bar shows the status item (A21) |
| ↓ / ↑ (in find field or list) | move selection; the detail follows |
| Return | the default action: open the selected issue in Jira; with the "Open {KEY} in Jira" row selected, open that key; with no selection, the detail statement's default button, which is always its one prominent button (§4.3 names it per statement), if it has one; otherwise nothing |
| double-click row | open in Jira |
| → (list focused, or find field empty) | open the Move menu for the selected issue: an AppKit `NSMenu` of Jira's transitions, in Jira's order, shown at E7 with `popUp(positioning: nil, at:in:)`. No item is highlighted until ↓ or ↑ (A20); Return then moves the issue with the highlighted transition; Esc closes the menu with no move. Nothing happens when the issue offers no transitions. |
| ⇧⌘M | open the More menu (same mechanism) |
| ⌘R | refresh now; also "Try again" |
| ⌘, | open Settings, focused on the field the current problem names, if any |
| ⌘? | JiraBar Help: opens `https://github.com/mamjed-cms/JiraBar#readme` in the default browser (OD10) |
| ⌘Q | quit |
| Esc | clear the find text; if empty, close the window (activation hand-back, §2.1) |
| Tab / Shift-Tab | focus order below |
| Space (Keyboard navigation on) | activate the focused button or menu |
| Control-click or right-click a row | context menu: Open in Jira · Move to ▸ (Jira's transitions). Choosing a transition first selects that row, so the pending state and the outcome show in the detail exactly as for the Move button (F3) |

Discoverability: the Move button's help tag and accessibility hint read "Move to… (→)"; the More button's read "More (⇧⌘M)"; the More menu and the secondary-click menu show their key equivalents (⌘R, ⌘,, ⌘?, ⌘Q); the README that JiraBar Help opens lists this keyboard map (fix during build, §15).

**Focus order, macOS Keyboard navigation on.** Initial focus is the find field. Tab then follows the visual order and wraps: find field → list → capped-notice link (when shown) → Settings → More → update row (when shown) → sync rail button (Refresh, or the state's fix button) → Move (when shown) → Open in Jira → find field. Detail statement buttons ("Try again", "Open Settings") take the Move and Open in Jira positions. A conditional control joins the order only while it is shown. Shift-Tab reverses the order.

**Keyboard navigation off.** macOS then moves Tab only between the find field and the list (`NSApplication.isFullKeyboardAccessEnabled` is false). Every action keeps a key path: Spotlight reopen (open the window), Return (open, unlisted key, statement default button), → then ↓ and Return (Move), ⇧⌘M (More: Open search results, Create issue, JiraBar Help, About JiraBar, Quit JiraBar, and the update notice when present), ⌘R (Refresh, Try again), ⌘, (Open Settings, focused), ⌘? (Help), ⌘Q, Esc. The capped-notice link and the update row are both reachable through More.

### 2.7 Behaviour rules

1. **Cached first (R3, P4).** On launch, the cached snapshot (owner-approved, OD5, §6.4) renders before any request; the first refresh replaces it in one step. Opening the window starts a refresh when the last attempt is older than 60 seconds; content never blanks while it runs.
2. **Selection stability (`SelectionPolicy`, F7).** A refresh keeps the selected key if it is still present. If it left, selection moves to the row that now sits in its place in list order (the next row, across section boundaries), else the previous row; it falls to none only when no rows remain, and then the default applies (A11). The selection is therefore never empty while rows are visible, except in the all-clear default on open, and the all-clear statement never appears as a fallback. List order and scroll position do not jump while the window is open; new rows insert in place. An outcome for a key that left the list shows in the sync rail, never under another issue (§3).
3. **Wake and network return (OD8, A22).** `ConnectivityMonitor` wraps `NWPathMonitor` (Network framework; "an observer that you use to monitor and react to network changes"). On `NSWorkspace.didWakeNotification`, JiraBar waits for a satisfied path (at most 60 s), then refreshes once; if the path is still unsatisfied after 60 s, the state becomes offline silently. While the sync state is offline (or the path was unsatisfied at the last failure), a change to a satisfied path triggers a refresh 2 s later (one per change; repeats inside 2 s coalesce). If a wake or network-return refresh fails as offline or unreachable, it is retried once 15 s later before the failure is recorded. A failure that happens while the path is unsatisfied is classified as offline whatever its `URLError` code.
4. **Moves are pessimistic.** Choosing a transition (from E7 or a row's context menu, which selects the row first) disables Move for that issue, shows "Moving to {status}…" with the transition's target status (`to.name`, P17; "Moving {key}…" when Jira sends no target), POSTs (P7), then refreshes. Move outcomes live in `IssueStore`, keyed by issue key and kept apart from the snapshot, so they survive the refresh and render even when the issue has left the list (§3). The success footnote names the status the refreshed issue reports, not the transition's target (F14). No in-app undo is offered or promised. From the keyboard a transition must be highlighted with ↓ before Return commits (§2.6).
5. **Notifications (OD8).** No new kinds. Background refreshes (timer, wake, network return, window open): an offline failure never notifies, whether the window is open or closed; it is carried by the sync rail and, once the data passes its budget, the dimmed status item. Other background failures render in place while the window is open, and post the existing notification through the unchanged `NotificationGate` when it is closed. A user-clicked Refresh (C1, ⌘R, Try again, or Refresh in the secondary-click menu) that fails always posts the notification, offline included, and also shows in the rail while the window is open (owner commit `708b3ef`, OD8). Move results render in place while the window is open; if it is closed when they finish, the existing notification posts.
6. **Markers (OD4: passive, in the window only).** Baseline = issue keys and their `updated` values at the moment the window last closed (A9, stored in the cache file). "New": key not in the baseline. "Changed": `updated` later than the baseline value. **Own actions (F10):** a key opened in Jira or moved from JiraBar is marked self-touched; when the window next opens, its baseline value is replaced by its latest fetched `updated` before markers are computed, so the edits the developer makes after "Open in Jira" do not mark it "Changed". Self-touched marks clear on that open. On first run (no baseline) no markers show. Markers clear when the window closes. They never post a notification, never change the status item and never make an issue need you.
7. **Find (`FindMatcher`).** Filters the cached list as you type: key prefix or all words in the summary, case- and diacritic-insensitive (A8). Sections stay; empty sections hide. Key-shaped text (`letters-digits`) that equals no listed key adds the row "Open {KEY} in Jira", even when listed keys start with that text. That row is first when its letters equal a project key present in the snapshot, and last, after the matches, otherwise. **Selection rule, on every text change (F18):** (a) the listed issue whose key equals the text (case-insensitive); else (b) the "Open {KEY} in Jira" row when its project key is in the snapshot; else (c) the first visible match in section order; else (d) the "Open {KEY} in Jira" row for a project not in the snapshot; with nothing visible, no selection, so the detail shows the no-match statement and Return does nothing. So "utf-8" selects a title match, not an issue that likely does not exist. The detail only ever shows a visible row. When the find text is cleared (Esc or the clear button), the selection from before typing returns if that issue is still listed, else the default (A11). A refresh while find text is present re-applies the filter and keeps the selection if it is still visible, else applies (c) then (d). **While loading without cache (F21)** the field stays enabled and focused: key-shaped text offers "Open {KEY} in Jira" by rule (d) (no request is needed to open a key), and other text shows the still-loading statement (§4.3). Find text clears when the window closes.
8. **Day and clock changes.** On `NSCalendarDayChanged`, `NSSystemClockDidChange` and `NSSystemTimeZoneDidChange`, re-rank the current snapshot without a request and update the status item, reason labels and detail; the selection is kept. A test covers a cached snapshot crossing midnight.

---

## 3. Surface-and-state matrix

The status item column follows §2.5a (OD6, OD7). "Dim" = `NSStatusBarButton.appearsDisabled = true`. "!" = an `exclamationmark.circle` symbol attachment in place of the count.

**Precedence (F6).** The sync rail and the status item show one sync condition at a time, the first that holds: (1) action needed: sign-in rejected, then query rejected, then invalid site, then account not confirmed; (2) unconfigured; (3) failed past budget: the latest attempt failed (offline, host unreachable, Jira server error or unreadable response) and the last success is older than the budget; (4) stale: the last success is older than the budget and the latest attempt did not fail (for example after sleep, before the wake refresh); (5) failed within budget: the same causes as (3) while the data is still inside the budget; (6) fresh. "Refreshing" adds progress in C1's frame to any of them. Capped ("+", the qualified "Needs you" header, E9) combines with any of them. (1) and (2) show "!"; (3) and (4) dim the status item; under (5) and (6) the count rules of §2.5a apply undimmed. A transient move outcome (4 s) replaces the rail line of (5) and (6) only; under (1) to (4) it is announced, and shown in the detail when the moved issue is still selected. `PopoverSummary` implements this order, and fixtures cover each pair that can hold together: stale + sign-in rejected, offline within budget + query rejected, offline within budget then past budget (one snapshot, two `now` values), server error within budget, capped + stale, capped + offline within budget, identity checking + stale, account not confirmed + capped.

| State | Trigger | Status item | Sync rail (E3) | Detail (E1) | Find + list (E5, E4) | Actions | Announcement |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Preview | DEBUG launch argument `-JiraBarFixture <state>` (§7.1) or Xcode preview | per fixture | per fixture | per fixture | per fixture | selection, find, Esc and close work; every route that would leave JiraBar or change Jira is inert | none |
| Unconfigured | site, credential or query missing; on Server the placeholder default `https://jira.example.com` counts as a missing site | mark + "!" | hidden | unconfigured statement + "Open Settings" (prominent, default; replaces A1) | hidden | Open Settings (Return, ⌘,); More | none |
| Loading, no cache | first fetch in flight | mark, dim, no count | "Loading issues from {site}…" + small progress | static placeholder lines (redacted), no shimmer | find enabled and focused for issue keys (§2.7.7); three placeholder rows | Refresh shows progress | "Loading issues" |
| Fresh, exceptions | success within budget, identity known, ≥ 1 needs you | mark + count ("+" when a lower bound) | "Updated {age}" | first needs-you issue | "Needs you" first, stage groups | all | on change of count while open: "{n} issues need you" |
| Fresh, all-clear | success, identity known, none need you, not capped, no unranked priority among your issues | mark alone | "Updated {age}" | all-clear statement with scope | stage groups | all except A1 (no selection) | "Nothing needs you" when it changes |
| Unranked priority, none found | success, none need you, ≥ 1 of your not-done issues has an unranked priority (§2.5) | mark + "0+" | "Updated {age}" | unranked all-clear statement (§4.3) | stage groups | all except A1 (no selection) | "Nothing found that needs you" when it changes |
| Capped, none need you | success, capped, none of the fetched issues needs you | mark + "0+" | "Updated {age} · first {n} shown" | capped all-clear statement | stage groups; E9 last row | Open search results | "None of the {n} issues shown need you" when it changes |
| Empty query | success, 0 issues | mark alone | "Updated {age}" | empty statement + "Open Settings" (prominent, default) | find hidden, list hidden | Open Settings (query focused; Return, ⌘,) | "Your query returns no issues" |
| Refreshing, cache | refresh in flight | unchanged | "Updating…" + progress in C1's frame | unchanged | unchanged | Refresh ignores repeats | none (completion announces only on change) |
| Failed within budget | latest attempt failed as offline, host unreachable, server error (5xx) or unreadable response; last success inside the budget | unchanged (§2.5a count rules, undimmed) | quiet line, no symbol: "Offline · updated {age}", "Can't reach {site} · updated {age}", "Jira returned an error ({code}) · updated {age}", "Jira sent a response JiraBar couldn't read · updated {age}"; icon Refresh | unchanged | unchanged | all; Move stays enabled and explains on use when offline | none for a background refresh (X1); the line, for a user-clicked Refresh |
| Stale | last success older than the budget; latest attempt did not fail | count kept, dim | clock + "Last updated {age}" + "Refresh" | unchanged; all-clear wording switches to past tense | unchanged | all | "Issues last updated {age}" on open |
| Failed past budget | latest attempt failed as in "Failed within budget"; last success older than the budget | count kept, dim | cause symbol + "Offline · last updated {age}", "Can't reach {site} · last updated {age}", "Jira returned an error ({code}) · last updated {age}" or "Jira sent a response JiraBar couldn't read · last updated {age}" + "Refresh" | unchanged; all-clear past tense | unchanged | all; Move stays enabled and explains on use when offline | offline: "You're offline. Showing issues from {age}."; others: the rail text |
| Unavailable, no cache | first fetch failed | offline, unreachable, server or unreadable cause: mark, dim, no count (never "0"); sign-in rejected, query rejected or invalid site: mark + "!" | hidden: the detail carries the condition | cause + remedy statement (§4.3) with its default button | hidden | the statement's buttons: "Try again" (Return when default, ⌘R); "Open Settings" (⌘,) | the statement's first line |
| Sign-in rejected | HTTP 401; on Server also 403; or a Server response with `X-AUSERNAME: anonymous` (P11, P19); also a move answered with one of these (F1) | mark + "!" | person badge + "Jira didn't accept your {credential}." (Server 403: "Jira refused access.") + "Open Settings" | unchanged (cached) | unchanged | Open Settings (credential focused) | same text |
| Query rejected | HTTP 400 with `errorMessages` (P16) | mark + "!" | triangle + "Jira couldn't run your query." + Jira's first message (2 lines) + "Open Settings" | unchanged | unchanged | Open Settings (query focused) | same text |
| Invalid site | `JiraEndpoints` returns nil | mark + "!" | "The Jira site address isn't valid." + "Open Settings" | unchanged or unavailable | unchanged or hidden | Open Settings (site focused) | same text |
| Identity checking | search succeeds; no identity source has answered; fewer than 3 counted probe failures (§2.5) | mark, dim, no count (OD7) | per precedence (normally "Updated {age}") | checking statement + "Try again" (prominent, default) | stage groups only; no "Needs you" section | Try again (Return, ⌘R) re-runs the probe and the search | "JiraBar is checking your Jira account" on open |
| Account not confirmed | 3 consecutive counted probe failures, or a Server `/rest/api/2/myself` 401 beside a successful search (§2.5) | mark + "!" (OD7) | `person.crop.circle.badge.questionmark` + "JiraBar couldn't confirm your Jira account." + "Open Settings" | not-confirmed statement + "Open Settings" (prominent, default) + "Try again" | stage groups only; no "Needs you" section | Open Settings (sign-in focused; Server personal access token: the username field; Return, ⌘,); Try again (⌘R) | same text |
| Capped | `IssueCountTitle.isCapped` true | count + "+" (with none needing you: the "Capped, none need you" row) | the fresh line appends " · first {n} shown" | normal; all-clear scoped to "the {n} issues shown" | "Needs you" header qualified: "Needs you · 2 of the first 10" (Server: "Needs you · 2 of 10 shown, 23 match"); E9 last row | Open search results | none |
| Find, match | text matches one or more issues | unchanged | unchanged | the selected match (§2.7.7) | filtered list | Return opens the selection | match count via list |
| Find, no match | text matches nothing and is not key-shaped | unchanged | unchanged | no-match statement; no selection | empty; all sections hide | Esc clears; Return does nothing | "No matches" |
| Find, unlisted key | key-shaped, equals no listed key | unchanged | unchanged | unlisted-key statement + "Open in Jira" | the row "Open {KEY} in Jira": first, and selected by rule (b), when its project key is in the snapshot; otherwise after the matches, and selected by rule (d) only when nothing else matches (§2.7.7) | Return opens the selection | none |
| Find, while loading | find text typed while "Loading, no cache" holds | mark, dim | loading line | key-shaped text: unlisted-key statement; other text: still-loading statement | key row only; placeholders | Return opens a key row | none |
| Move pending | POST in flight (from E7, or a row's context menu, which selects the row first) | unchanged | unchanged | status line "Moving to {status}…" (no target: "Moving {key}…"), Move disabled for this issue | row status symbol replaced by small progress | others available | "Moving {key} to {status}" |
| Move succeeded, still listed | 2xx, refresh succeeded, key present | per new snapshot | normal | status shows the status Jira now reports; footnote "Moved to {status}" for 4 s, named from the refreshed issue's status (F14) | row re-sorts into its new section | all | "Moved {key} to {status}" |
| Move succeeded, left the list | 2xx, refresh succeeded, key absent | per new snapshot | "Moved {key}. It's no longer in your list." for 4 s (precedence above) | selection moves per §2.7.2 | row removed in place | all | same text |
| Move succeeded, refresh failed | 2xx, then the refresh fails | per the failure's state | "Moved {key} · couldn't refresh" + "Refresh", in place of the failed-within-budget line, until the next successful refresh; under (1) to (4) that state's line shows instead | for that issue: status line "Moved. Refresh to see its new status."; Move stays disabled | unchanged | Refresh | "Moved {key}. Couldn't refresh." |
| Move failed, needs fields | 400 with field `errors` (P15) | unchanged | unchanged | inline under status: "Jira needs more details to move {key} to {status}. Open in Jira to finish." (no target: "…to move {key}. Open in Jira to finish.") | unchanged | Open in Jira (A1, default) | same text |
| Move failed, sign-in rejected | 401 (P17); on Server also 403 | mark + "!" (Sign-in rejected state) | the sign-in-rejected line + "Open Settings" | inline under status: "Couldn't move {key}. Jira didn't accept your {credential}." + "Open Settings" (credential focused); Move enabled again | unchanged | Open Settings | same text |
| Move failed, conflicting change | 409 (P17, Cloud) | unchanged | unchanged | inline: "Jira reported a conflicting change to {key}. Try the move again." Move enabled again; a refresh runs | refreshed | Move (→) | same text |
| Move failed, not accepted | 400 without field errors, Data Center 500 (P17), a Cloud 403, or any other non-2xx | unchanged | unchanged | inline: "Jira didn't accept this move ({code}). Open in Jira to move it there." then Jira's first `errorMessages` line when the body has one; a refresh runs | refreshed | Open in Jira (A1, default) | same text |
| Move failed, not found | 404 (P17) | unchanged | unchanged | inline: "Jira couldn't find {key}, or you can't view it. Open in Jira to check." then a refresh runs | row leaves on refresh if absent | Open in Jira | same text |
| Move failed, offline | no network; the request was not sent | unchanged | per precedence (offline line) | inline: "Couldn't move {key}: you're offline. Move it again when you're connected." Move enabled again | unchanged | Move, once connected | same text |
| Move failed, lost contact | host unreachable or timed out after the request may have reached Jira | unchanged | per precedence | inline: "JiraBar lost contact with {site} while moving {key}. Refresh to see its status." Move stays disabled until a refresh succeeds | unchanged | Refresh (⌘R) | same text |
| Issue gone between refreshes | key absent from new snapshot | per snapshot | normal | if it was selected: the row now in its place, else the previous row (§2.7.2) | row removed in place | all | none |
| Opened as a panel | reopen from Finder or Spotlight (§2.1) | per state | per state | per state | per state | all; Esc, deactivation or a status item click closes it (the click then opens the popover) | none |
| Long strings | summary to 255 chars; long status and priority names; keys to 17 characters | n/a | n/a | summary shows 3 lines, tail truncation; full text in accessibility label | rows keep the §2.2 width budget; headers truncate tail | n/a | n/a |
| Very many | maxResults in the hundreds | count may reach "99+" width | n/a | n/a | list scrolls; lazy rows; "Needs you" shows all of its rows | n/a | n/a |
| Null fields | no due date, priority, assignee, or `updated` | n/a | n/a | "No due date", "No priority", "Unassigned", "Last change time not available" | no reason label when no reason applies; an unassigned issue never needs you | n/a | n/a |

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

### 4.2 Sync rail

| State | Copy | Button |
| --- | --- | --- |
| Fresh | Updated {age} (capped: Updated {age} · first {n} shown) | icon: Refresh now |
| Refreshing | Updating… | progress |
| Loading | Loading issues from {site}… | progress |
| Failed within budget (quiet, no symbol) | Offline · updated {age} / Can't reach {site} · updated {age} / Jira returned an error ({code}) · updated {age} / Jira sent a response JiraBar couldn't read · updated {age} | icon: Refresh now |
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

### 4.3 Selected-issue detail

| State | Copy |
| --- | --- |
| Reason line (issues that need you) | every reason, strongest first, joined by " · ": "Overdue by 1 day · Highest priority", "Due today", "Due tomorrow", "Due in 2 days", "Highest priority" (the Jira name + "priority"); markers append "New" or "Changed" |
| Facts | "Due Mon 21 Dec" or "No due date" · "Highest priority" or "No priority" (omitted when the reason line shows it; unranked: "Urgent priority · not ranked by JiraBar") · "Changed in Jira 3 h ago" or "Last change time not available". For an issue with a reason that does not need you, the reason leads: "Overdue by 2 days · assigned to {name}" or "Due today · unassigned", then the rest |
| Metadata | "ABC-123 · {assignee} · Bug · Web" (with the hash and project icons); "Unassigned" when there is no assignee |
| Primary button | Open in Jira |
| Move button | Move to… (menu items are Jira's transition names, in Jira's order) |
| No transitions | status renders as text; no Move button |
| All-clear (fresh) | **Nothing needs you** / "None of the 12 issues from your query is assigned to you and overdue, due within 2 days, or at {topPriorities}." / "Select an issue to see its details." |
| All-clear (unranked priority) | **Nothing found that needs you** / the fresh scope line / "JiraBar doesn't rank the priority “{name}”, used by {n} of your issues." (two or more names: "JiraBar doesn't rank the priorities “{name}” and “{name}”, used by {n} of your issues.") |
| All-clear (capped) | **Nothing needs you in the issues shown** / "None of the 10 issues shown is assigned to you and overdue, due within 2 days, or at {topPriorities}. More match your query in Jira." |
| All-clear (stale) | **Nothing needed you when last updated** / same scope line in the past tense |
| Empty query | **Your query returns no issues** / "Change the query in Settings to see issues here." / button "Open Settings" (prominent, default) |
| Unconfigured | **Connect JiraBar to Jira** / "Add {missing parts} in Settings." where missing parts is a list of "your Jira site", "your email and API token" (or "a personal access token", "your username and password"), "a query" / button "Open Settings" (prominent, default) |
| Unavailable, offline | **You're offline** / "JiraBar loads your issues when you're connected." / button "Try again" (prominent, default) |
| Unavailable, unreachable | **Can't reach {site}** / "Check the site address in Settings, or try again." / buttons "Try again" (prominent, default), "Open Settings" (bordered) |
| Unavailable, server error or unreadable | **Jira returned an error ({code})** or **Jira sent a response JiraBar couldn't read** / "Try again in a few minutes." / button "Try again" (prominent, default) |
| Unavailable, rejected sign-in | **Jira didn't accept your {credential}** / "Check your sign-in in Settings." / button "Open Settings" (prominent, default) |
| Unavailable, Server 403 | **Jira refused access** / "Check your sign-in in Settings." / button "Open Settings" (prominent, default) |
| Unavailable, rejected query | **Jira couldn't run your query** / "{Jira's first error message}" / button "Open Settings" (prominent, default) |
| Identity checking | **Checking which issues are yours** / "JiraBar hasn't confirmed your Jira account yet and tries again with each update. Issues are listed by status until then." / button "Try again" (prominent, default) |
| Account not confirmed | **Can't tell which issues are yours** / "JiraBar couldn't confirm your Jira account, so no issue is marked “Needs you”. Check your sign-in in Settings." / buttons "Open Settings" (prominent, default), "Try again" (bordered) |
| Account not confirmed (Server personal access token, `/myself` 401) | **Can't tell which issues are yours** / "Your Jira server doesn't say who is signed in with this token. Add your Jira username in Settings so JiraBar can mark your issues." / buttons "Open Settings" (prominent, default; username field focused), "Try again" (bordered) |
| Find, no match | **No match** / "No issue here matches “{text}”. Press Esc to clear." |
| Find, still loading | **Issues are still loading** / "Type an issue key, such as ABC-123, to open it now." |
| Find, unlisted key | **{KEY}** / "This issue isn't among the issues shown here." / button "Open in Jira" (prominent, default) |
| Move pending | Moving to {status}… (no target: Moving {key}…) |
| Move succeeded | Moved to {status} |
| Move succeeded, refresh failed | Moved. Refresh to see its new status. |
| Move failures | see the §3 "Move failed" rows, one per class with its remedy (copy is final there) |

### 4.4 List, find and chrome

| Element | Copy |
| --- | --- |
| Section headers | "Needs you" + count; when capped, "Needs you · 2 of the first 10" (Server, total known: "Needs you · 2 of 10 shown, 23 match"); otherwise Jira's status name + count |
| Row reason labels | "Overdue", "Today", "Tomorrow", "In 2 days", the priority name (with symbol in "Needs you"; plain secondary text elsewhere) |
| Markers | rows: symbols with the accessibility labels "New" and "Changed"; detail: the words "New" and "Changed" |
| Capped notice (Server, total known) | "Showing 10 of 23 issues. “Needs you” checks only these." + link "Open search results" |
| Capped notice (Cloud, no total) | "Showing the first 10 issues. More match your query." + link "Open search results" |
| Find prompt | Find by key or title |
| Find, unlisted key row | Open {KEY} in Jira |
| Move button | label "Move to…"; help tag and accessibility hint "Move to… (→)" |
| Command rail | Settings (icon, help "Settings (⌘,)"); More (icon, help "More (⇧⌘M)") → Open search results · Create issue · JiraBar Help (⌘?) · About JiraBar · Quit JiraBar (⌘Q) · New version available (when present) |
| Fixture label (fixture launch only) | "Fixture · {state}" in `.footnote` `.secondary` beside the Settings button; never replaces state content |
| Update row | New version available |
| Secondary-click menu | Refresh (⌘R) · Settings… (⌘,) · JiraBar Help (⌘?) · About JiraBar · Quit JiraBar (⌘Q) · New version available |

Copy check (`JOB-12`, `HON-01`): every behaviour stated above traces to P1 to P20 or R1 to R8, to an owner decision (OD1 to OD10), or is a behaviour this specification builds (ranking rule, identity match and retry, cache, markers, find, activation hand-back, automatic recovery on network return). No line claims a notification, undo, follow-up or freshness promise that the build does not perform. "JiraBar loads your issues when you're connected" is true only because §2.7.3 refreshes on network return. "JiraBar Help" opens the README the owner named (OD10).

---

## 5. Accessibility plan

| Gate | Plan | Verification (blocked until rendered) |
| --- | --- | --- |
| A11Y-01, -02 contrast | Semantic colours only; secondary text on the system popover material; overdue red only on a symbol beside text | Measure light, dark, Increase Contrast, Reduce Transparency, over a busy wallpaper |
| A11Y-03 colour independence | Stage = symbol fill + status name; reason = symbol + text; marker = shape + accessibility label; status item states = shape ("!", "0+"), dim plus label; selection = system highlight plus VoiceOver selected trait | Monochrome screenshot pass; Differentiate Without Colour on; the dim and plain status item side by side in a grayscale capture (phase 1); if dim does not read, the owner decides any added shape (§2.5a) |
| A11Y-04 focus visible | System focus rings on field, buttons, menus; list selection highlight; no custom focus removal | Keyboard-only run |
| A11Y-05 names | Every icon button has a label ("Refresh now", "Settings", "More"); marker symbols "New", "Changed"; status item label per §4.1; rows combine children into key, summary, status name, then the marker when present: "ABC-123, Fix login redirect loop, In Progress, changed", with value = the reason ("Overdue by 1 day"); the "Open {KEY} in Jira" row reads "Open ABC-140 in Jira, not in your list"; the Move button's hint "Move to… (→)" | VoiceOver pass, including a row with a marker and a "Needs you" row (status name heard) |
| A11Y-06 targets | Rows ≥ 24 pt; icon buttons 24 × 24 pt hit areas; status item system size | Accessibility Inspector |
| A11Y-07 keyboard | §2.6 map and focus order; the window opens from the keyboard through Spotlight as the reopen panel (§2.1, A21), whether or not the menu bar shows the status item; every action reachable without a pointer with Keyboard navigation on and off; Move needs an explicit ↓ before Return; activation returns to the previous app on close (§2.1); no hover-only function anywhere | Keyboard-only run of all states with Keyboard navigation on and off, starting from Spotlight (⌘Space, "JiraBar", Return) with the status item hidden by a crowded menu bar, including Esc and status-item close (activation lands in the previous app), → ↓ Return (no item pre-highlighted), ⇧⌘M, and every statement's default button by Return |
| A11Y-08 announcements | `AccessibilityNotification.Announcement` for refresh results that change the count, failures, and move results (including a moved issue that left the list); nothing announced on routine unchanged refreshes (X1) | VoiceOver pass |
| A11Y-09 motion | `accessibilityReduceMotion` → detail swap, row moves and count changes immediate; no shimmer on placeholders | Reduce Motion on |
| A11Y-11 structure | The detail summary is the heading (`accessibilityHeading(.h1)`); with no issue selected, the statement's bold first line is the heading (all-clear in each variant, empty, unconfigured, unavailable, identity checking, account not confirmed, find no match, still loading, unlisted key); section headers `.isHeader` with `accessibilityHeading(.h2)`; custom rotor `accessibilityRotor("Needs you")` over exception rows | VoiceOver rotor and headings |
| A11Y-12 errors | Every failure in text, beside the thing it blocks, with the remedy | State fixtures |
| VoiceOver actions | Rows and detail expose `accessibilityActions`: "Open in Jira", and one "Move to {status}" per transition (the transition name instead when Jira sends no target or two transitions share one) | VoiceOver actions menu |
| Text size | Semantic text styles only; at the largest system text size the reserved detail height is computed from the text size on open, the facts line wraps to two lines and the list shows fewer rows; tiers never reorder | Largest text setting |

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
| `SelectionPolicy` | `afterRefresh(previous:rows:)` and `afterRemoval` per §2.7.2; `default(rows:)` per A11 | selected row leaves mid-section, last row of a section leaves while "Needs you" has rows, last row of the list leaves, no rows remain |
| `ChangeLedger` | `markers(current:baseline:selfTouched:)` → new or changed; `rebaseline(selfTouched:latest:)` (F10) | first run shows no markers; an issue opened in Jira then edited shows no "Changed" on the next open; an issue changed by someone else does |
| `FindMatcher` | `keyCandidate(_:)`, `matches(_:text:)`, `selection(text:visible:previous:projectKeys:loading:)` per §2.7.7 rules (a) to (d) | lowercase keys, diacritics, multi-word; exact key; unlisted key of a known project with prefix matches; key-shaped word ("utf-8") of an unknown project; no match; while loading; restore on clear |
| `Route` | issue(key), searchResults, createIssue, help (`https://github.com/mamjed-cms/JiraBar#readme`, OD10), settings(focus:), about, releasePage(URL); `url(endpoints:jql:)` for web routes via `JiraEndpoints` | every route, invalid configuration returns nil, help needs no configuration |

Existing `Core/` types stay: `JiraEndpoints`, `JiraAuth`, `IssueCountTitle` (its capped logic feeds `isCapped`), `NotificationGate`, `RefreshInterval`, `CachedSecret`, `VersionComparator`.

### 6.3 Presentation (pure and testable in `Core/Presentation/`; tokens and views in the app target)

| Type | Responsibility |
| --- | --- |
| `PopoverSummary` (Summary) | `make(state:ranked:markers:moves:selection:find:now:refreshMinutes:site:authKind:)` → rail content (text, symbol name, severity, button route) resolved by the §3 precedence, detail content (issue with reason and facts lines, or a statement: all-clear variants, empty, unconfigured, loading, unavailable, identity checking, account not confirmed, find statements) with its default button, sections and rows (including the qualified capped header and each row's accessibility label), capped notice, status item content per §2.5a, and the announcement for the change. Copy is resolved here from §4, so every string is unit-testable without views. Foundation only: symbols are SF Symbol names as strings, emphasis is an enum. |
| `StatusItemContent` | title (count, "N+", "0+" or nil), symbol (nil or exclamation), dimmed, accessibility label, help text, per §2.5a (OD6, OD7); one version, no switch |
| `PreviewFixtures` (in `Core/Presentation/`, so tests can run every fixture) | fixed `now` (Tuesday 22 December 2026, 09:30 local), Gregorian calendar, a fixed time zone; the fixture catalogue of §7.1; fictional site, keys, names and summaries only |
| `DesignTokens` (app target) | §2.3 (SwiftUI fonts, spacing, symbols, layout constants) |

The O3 and R5 acceptance test runs every fixture through `PopoverSummary` and asserts that no cached render lacks an age, and that the status item shows the plain mark only when the data is verified current, the identity is known, nothing needs you, the set is not capped and no priority of yours is unranked (OD6).

### 6.4 App layer

| Type | Responsibility |
| --- | --- |
| `AppDelegate` | `@main` coordinator: creates the store and controller, owns the timer (`scheduleRefreshTimer` kept), update check, Settings and About windows (existing reuse logic), wake observer, the day, clock and time-zone observers of §2.7.8, `applicationShouldHandleReopen(_:hasVisibleWindows:)` (§2.1), and, in DEBUG builds, the fixture launch of §7.1 |
| `IssueStore` (`@MainActor`, `@Observable`) | `SyncState`, identity state, ranked result, markers and self-touched keys, selection and the selection from before find, find text, `MoveOutcome` per issue key; `refresh(trigger:)` (timer, wake, networkReturn, windowOpen, userInitiated) with the existing generation counter, running the identity probe first while the identity is not known; `move(key:transitionID:)`; posts notifications per §2.7.5; loads, saves and clears the cache |
| `ConnectivityMonitor` | wraps `NWPathMonitor`; publishes satisfied or unsatisfied; drives the wake wait, the network-return refresh and the one delayed retry (§2.7.3) |
| `SnapshotCache` | JSON file in the app's sandbox container (Application Support), atomic writes. Owner-approved (OD5). Holds no credentials (unit test asserts no Keychain value appears), no plain email, username or `accountId` (only the identity digest). Deleted when the query signature changes, when the account signature changes or a response reports a different signed-in identity, and on sign-out (the credential is removed in Settings, which leaves JiraBar unconfigured). |
| `StatusItemController` | `NSStatusItem`, applies `StatusItemContent`, click routing, `NSPopover` and the reopen panel (§2.1), previous-app record and activation hand-back (§2.1), secondary-click `NSMenu` with key equivalents |
| Views | `PopoverRootView`, `SyncRail`, `IssueDetailView` (fixed height), `DetailStatementView` (all-clear variants, empty, unconfigured, unavailable, identity checking, account not confirmed, find statements), `FindField`, `IssueListView`, `IssueRow`, `ReasonLabel`, `MarkerSymbol`, `StageSymbol`, `MoveButton` and `MoreButton` (both pop up an AppKit `NSMenu` with `popUp(positioning:at:in:)`), `CommandRail`, `UpdateNoticeRow`, `PlaceholderRows`, `ReopenPanel` |

`JiraClient` signature stays closure-based; the failure path additionally hands back the HTTP status and body, and the search success path the `X-AUSERNAME` header, so `SyncFailure.classify` and `SignedInIdentity` can run in `Core/`.

---

## 7. Phased build plan

| Phase | Scope | Exit |
| --- | --- | --- |
| 0 | This specification (revision 3) | Owner answers §8 Q9 to Q11 (nonblocking; each has a recommended answer that phase 1 builds). The rendered follow-up critique runs after phase 1, from the re-frozen `REVIEW-PACKET.md` with the phase 1 screenshots attached |
| 1. Fixtures prototype | §7.1: `Core/` domain types and policies with tests; `PopoverSummary` with copy and precedence tests; the fixture catalogue; every view rendered from fixtures in the real status item, popover and reopen panel through the DEBUG fixture launch. No network change. | §7.1 exit checks, then the rendered follow-up critique writes `REVIEW.json` |
| 2. Vertical slice: pick the next issue | Real data end to end for the main job only: added search fields, identity sources and retry policy, cache on disk, status item content, popover and reopen panel with sync rail, detail, list ("Needs you" and stage groups), Open in Jira (button, Return, double-click), Refresh, activation hand-back, failure classification for offline, unreachable, sign-in rejected, stale, connectivity monitor with network-return recovery and silent background offline failures. The old Preferences window and the old row behaviour for everything else stay. | One week of owner use with local `os_signpost` intervals (§9 signals); RQ1 and RQ5 read |
| 3 | Find (J1-R1) and Move (J1-R2) with all their states; markers (OD4) | State fixtures pass; keyboard-only run with Keyboard navigation on and off (opening from Spotlight, focus order, → ↓ Return with no pre-highlight, ⇧⌘M, activation hand-back after Esc) |
| 4 | Settings surface (`.considered/settings/DESIGN.md`) | its own exit |
| 5. Polish under constraints | dark and light, accent tints, largest text, VoiceOver, Reduce Motion, Increase Contrast, Reduce Transparency, keyboard only | §5 gates verified, not assumed |
| 6. Failures and hardware | first launch, offline with and without cache, login before Wi-Fi joins, stale after sleep, wake before the network returns, overnight stale across midnight, expired token, deleted issue, rejected query; a 13-inch notched display with a crowded menu bar that hides the status item (Spotlight opens the reopen panel, A21) and a secondary display | Measured on hardware, limitations written down |

### 7.1 Phase 1 prototype brief (for the implementer)

**Goal.** A fixtures-driven issue window wired into the real status item. It shows every §3 state from safe fictional data and can be launched straight into a chosen state, so layout, copy, precedence and the keyboard model can be judged, and screenshotted, before any real data flows (phase 2). Scope rules: this specification is the source of truth; no new Defaults or Keychain keys; no entitlement change; closure-based networking untouched because nothing here calls the network; no change to the existing release behaviour, which keeps running when no fixture argument is given.

**Launch.** DEBUG builds only (`#if DEBUG`). Arguments are read from `ProcessInfo.processInfo.arguments` (Apple: "the command-line arguments for the process"), never through `UserDefaults` or `Defaults`, so no defaults key is created or read:

| Argument | Effect |
| --- | --- |
| `-JiraBarFixture <state>` | start in fixture mode on that fixture; the window opens automatically 0.5 s after launch, anchored to the status item |
| `-JiraBarFixture list` | print every fixture name, one per line, and exit with status 0; an unknown name prints the same list to standard error and exits with status 64 |
| `-JiraBarPresentation panel` | open the reopen panel (§2.1) instead of the popover; use it when the menu bar hides the status item |
| `-JiraBarAppearance light` or `dark` | set `NSApp.appearance` for the session, so light and dark captures need no system change |

Fixture mode never constructs `JiraClient`, never reads the Keychain, never reads or writes the snapshot cache, never posts a notification, starts no timer, wake or connectivity observer and no update check. Routes that would leave JiraBar (Open in Jira, Open search results, Create issue, JiraBar Help, the release page) and Settings or About log the route with `os_log` and do nothing. Choosing a transition plays the fixture's scripted outcome: pending for 1 s, then the outcome. Fixtures with steps advance one step on Refresh (⌘R or C1); the rail and status item then show the next step. The command rail shows "Fixture · {state}" (§4.4).

**Fixed data.** `now` = Tuesday 22 December 2026, 09:30, Gregorian calendar, a fixed time zone; refresh interval 5 min (budget 10 min); signed-in user "Avery Quinn"; colleagues "Sam Rivera", "Noor Haddad"; sites `acme.atlassian.net` (Cloud) and `jira.acme.example` (Server); projects ABC, OPS, WEB; summaries are invented engineering tasks. Nothing comes from a real Jira site, account or person.

**Fixture catalogue.** Every name is a `PreviewFixtures` case and a valid `-JiraBarFixture` value. Each §3 row is covered by at least one fixture; a test asserts the mapping.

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
| Move | `movePending`, `moveSucceededStillListed`, `moveSucceededLeftList`, `moveSucceededRefreshFailed`, `moveNeedsFields`, `moveSignInRejected`, `moveConflict`, `moveNotAccepted` (400 with an `errorMessages` line), `moveNotFound`, `moveOffline`, `moveLostContact`, `moveFromContextMenuFailed` (an unselected row's context-menu move that needs fields) |
| Selection and markers | `selectionFallback` (step 2 removes the selected last row of a stage section while "Needs you" has rows), `issueGone`, `markersSelfTouched` (step 2: an issue opened in Jira and then edited shows no "Changed"; a colleague's edit does), `midnightRollover` (step 2 crosses midnight; reasons re-rank with no request) |
| Extremes | `longStrings` (255-character summary, 17-character key, long status and priority names, every trailing row item present), `veryMany` (200 issues), `nullFields`, `detailOneLine`, `detailSixLine` |
| Precedence pairs | `staleSignInRejected`, `offlineQueryRejected`, `cappedStale`, `cappedOffline`, `identityCheckingStale`, `accountNotConfirmedCapped` |

`-JiraBarPresentation panel` combines with any fixture; `exceptions` and `allClear` are the required panel captures.

**Files to create.** Every new folder sits inside an existing file-system-synchronized group (`JiraBar/Core`, `JiraBar/Views`, `jiraBarTests`), so the project file needs no edit. `Core/` is compiled into both the app and the hostless test target (§6.2), so everything a test touches goes there, Foundation-only.

| Location | Files | Target |
| --- | --- | --- |
| `JiraBar/Core/` | `IssueRecord.swift` (with `WorkflowStage`, `PriorityRank`, `TransitionOption`), `JiraDate.swift`, `SignedInIdentity.swift`, `IdentityPolicy.swift`, `IssueSnapshot.swift`, `SyncFailure.swift`, `SyncState.swift`, `MoveOutcome.swift`, `FreshnessPolicy.swift`, `NeedsYouPolicy.swift`, `SelectionPolicy.swift`, `ChangeLedger.swift`, `FindMatcher.swift`, `Route.swift` | app and tests |
| `JiraBar/Core/Presentation/` | `PopoverSummary.swift`, `PopoverCopy.swift` (the §4 strings, in one place), `StatusItemContent.swift`, `PreviewFixtures.swift` (`#if DEBUG`), `FixtureLaunchOptions.swift` (pure parser of the arguments above) | app and tests |
| `JiraBar/Views/Popover/` | `DesignTokens.swift`, `PopoverRootView.swift` (starts with the raw `CONTRACT.md` block in a `/* */` comment, byte-identical), `SyncRail.swift`, `IssueDetailView.swift`, `DetailStatementView.swift`, `FindField.swift`, `IssueListView.swift`, `IssueRow.swift`, `ReasonLabel.swift`, `MarkerSymbol.swift`, `StageSymbol.swift`, `MoveButton.swift`, `MoreButton.swift`, `CommandRail.swift`, `UpdateNoticeRow.swift`, `PlaceholderRows.swift` | app |
| `JiraBar/Views/StatusItem/` | `StatusItemController.swift` (status item content, click routing, popover, secondary-click menu, activation hand-back), `ReopenPanel.swift`, `FixtureSession.swift` (`#if DEBUG`: holds the fixture state, steps, scripted moves and inert routes) | app |
| `JiraBar/AppDelegate.swift` (edit) | in DEBUG, when `FixtureLaunchOptions` parses a fixture, start `FixtureSession` with `StatusItemController` instead of the refresh path; otherwise unchanged. `applicationShouldHandleReopen(_:hasVisibleWindows:)` opens the reopen panel in fixture mode only (the real path waits for phase 2) | app |
| `jiraBarTests/` | `NeedsYouPolicyTests.swift`, `FreshnessPolicyTests.swift`, `PopoverSummaryPrecedenceTests.swift`, `PopoverSummaryCopyTests.swift`, `SelectionPolicyTests.swift`, `FindMatcherTests.swift`, `IdentityPolicyTests.swift`, `MoveOutcomeTests.swift`, `SyncFailureTests.swift`, `ChangeLedgerTests.swift`, `StatusItemContentTests.swift`, `FixtureCatalogueTests.swift`, `FixtureLaunchOptionsTests.swift`, `JiraDateTests.swift` (Swift Testing, `import Testing`, as the existing tests) | tests |

**Pure and unit-tested (required before any screenshot is judged).**

| Logic | Type | Must prove |
| --- | --- | --- |
| Priority | `NeedsYouPolicy` | the OD2 rule with the OD9 window (overdue, today, today + 1, today + 2; not today + 3) on local days across a time-zone change; done, unassigned and others excluded; recognised non-top names never trigger; unranked names make the count a lower bound; all reasons strongest first; the order inside "Needs you" |
| Freshness | `FreshnessPolicy` | budget = max(2 × interval, 10 min) for 1, 5, 30 and 1440 minutes; fresh one second before the budget and stale at it; future `fetchedAt` |
| Summary precedence | `PopoverSummary`, `StatusItemContent` | the six-level §3 order with every listed pair; "!" for (1) and (2), dim for (3) and (4), undimmed for (5) and (6); a failed-within-budget fixture with `now` moved past the budget becomes dim; the O3 and R5 acceptance test over every fixture (§6.3); every statement names one default button |
| Selection rule | `SelectionPolicy`, `FindMatcher` | §2.7.2 fallback (next, else previous, else none and the default); never none while rows remain except the all-clear default; find rules (a) to (d), including "utf-8" choosing a title match and "ABC-140" choosing the key row |
| Also | `IdentityPolicy`, `MoveOutcome.classify`, `SyncFailure.classify`, `ChangeLedger`, `FixtureLaunchOptions` | per §6.2 |

**Exit checks.**

1. `xcodebuild -project jiraBar.xcodeproj -scheme jiraBar -destination 'platform=macOS' build` and `xcodebuild … test` pass; the four required suites and `FixtureCatalogueTests` are green.
2. `-JiraBarFixture list` prints every name in the catalogue; each launches, shows the real status item in its §2.5a variant and opens the window in its state; an unknown name exits with status 64.
3. Fixture mode makes no network request, Keychain read, cache write or notification: `JiraClient`, `CachedSecret`, the cache and `sendNotification` are not reachable from `FixtureSession` (reviewed in the diff), and a run under the fixture build shows no outgoing connection from JiraBar.
4. A Release build contains no fixture code: `strings` on the Release binary finds no `JiraBarFixture`.
5. **Screenshots, from the live desktop.** The owner first grants Screen Recording permission to the capturing tool (System Settings → Privacy & Security → Screen & System Audio Recording); capture then uses `screencapture` on the live desktop, never a simulator or an offscreen render. Required set, each in light and dark: `normal`, `exceptions`, `allClear`, `stale`, `empty` (owner brief), `unconfigured`, `loading`, `offlineWithinBudget`, `offlinePastBudget`, `signInRejected`, `capped`, `cappedNoneNeedYou`, `unrankedPriority`, `identityChecking`, `accountNotConfirmed`, `moveNotAccepted`, `findUnlistedKey`, `longStrings`, and `exceptions` plus `allClear` in the reopen panel. Plus a menu bar close-up of each status item variant (count, "N+", mark alone, "0+", dim, "!"), also converted to grayscale. Files go to `.considered/menu-bar-popover/renders/<fixture>-<light|dark>.png` with a `RENDER-EVIDENCE.json` from the considered template, validated with `considered render`.
6. The `detailOneLine` and `detailSixLine` captures show identical row positions; held-↓ scanning shows no stacked fades (§2.3).
7. In the grayscale close-ups the dim status item reads apart from the plain mark; if it does not, the owner is asked (§2.5a).
8. Keyboard in fixture mode: Return, → ↓ Return, Esc, ⇧⌘M, Tab with Keyboard navigation on and off; `open -a` on the running fixture build opens the reopen panel (first evidence for A21).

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
11. **Dimming while offline inside the freshness budget** (review F6 against OD8's wording). Resolved (OD11): the status item dims for an offline failure only once the data is past its freshness budget, never on the first failed refresh. Inside the budget the count stays undimmed and the window's rail ("Offline · updated 3 min ago") and the accessibility label carry the failure (§3 precedence 5; X1, O5). Declined: dimming as soon as JiraBar is offline at any age.

### Open

9. **Capped sets.** Recommended: while the set is capped, Settings adds one line under "Show up to … issues": "Raise the limit, or sort your query by due date, so “Needs you” sees your most urgent issues." Alternative: no guidance beyond the existing capped notice.

## 9. Outcomes served

| Outcome | Statement | Measure | Signal | Acceptance check | Confidence |
| --- | --- | --- | --- | --- | --- |
| O1 | Minimize the time to identify which open issue needs attention now after a focus block | time from window open to first issue opened | `os_signpost` interval `PickNext`: begin on window open, end on Open in Jira | When a focus block ends, the developer can open the issue that needs them first with one click and one Return, without scrolling. (hypothesis) | hypothesis |
| O2 | Minimize the likelihood of opening the browser to decide what to work on next | "Open search results" uses per window open | log event `search.open` / `window.open` | When choosing between issues, the developer can see reason, status, due and last change in the window. (hypothesis) | hypothesis |
| O3 | Minimize the likelihood of acting on out-of-date issue data without knowing its age | renders of cached data without a visible age (target 0) | unit test over every `PopoverSummary` fixture; log `render.stale` | When the data is past its budget, the developer can see "Last updated {age}" and a dimmed status item before acting. (hypothesis) | hypothesis |
| O4 | Minimize the time to open a mentioned issue by its key or title words | time from window open to issue opened via find | interval `FindOpen` | After a ping, the developer can type a key and press Return to open it, listed or not. (hypothesis) | hypothesis |
| O5 | Minimize the count of interruptions caused by routine refreshes | notifications per day on background refresh; status item changes per day | counters `notify.background`, `statusItem.change` | During a routine day, a refresh that changes nothing changes nothing visible. (hypothesis) | hypothesis |
| O6 | Minimize the number of steps to change an issue's workflow status | clicks or keys from window open to transition success | interval `Move` | After finishing work, the developer can move the selected issue with →, ↓ and Return. (hypothesis) | hypothesis |
| O7 | Minimize the likelihood that a new or changed issue goes unnoticed until someone pings | owner self-report | `marker.shown` | When the window opens after a change in Jira, the developer can see which listed issues are new or changed since the window last closed, with no notification. (hypothesis) | hypothesis |

Signals are local logs only; JiraBar has no telemetry and this design adds none. Post-ship: if a measure does not move, reopen `jobs`, record the failed outcome and that the arrival state was assumed.

## 10. Decisions

### D1: A popover-style window under the status item, with the menu kept for commands
**Context:** the job needs freshness, a selected-issue detail, find with focus, and in-place results.
**Decision:** `NSStatusItem` + `NSPopover` hosting SwiftUI; a compact `NSMenu` on secondary click.
**Alternatives rejected:**
- SwiftUI `MenuBarExtra` with `.menuBarExtraStyle(.window)` — its documented topics (checked 2026-12-22) are initializers with an optional `isInserted` binding, which controls presence in the menu bar, not whether the window is open; there is no documented way to open or close the window from code (needed for Esc, closing after "Open in Jira", and the secondary-click menu). It documents no equivalent of `NSStatusBarButton.appearsDisabled` for the dim state, and it would move the app to a SwiftUI `App` lifecycle while `AppDelegate` is the documented coordinator.
- Keep the `NSMenu` and only reorder it — cannot keep a text field focused across rebuilds or show a detail beside a selection; Apple's guidance for menu bar extras allows a popover when a menu is too limited.
**Consequences:** keeps the owner's status item work (template mark, count title, last-good count); adds one controller type.

### D2: Master list with the first exception pre-selected in a detail
**Context:** dealt hand (`object-dossier`, `master-detail-split`, `exception-first`).
**Decision:** the detail opens on the first "Needs you" issue; the list stays visible below.
**Alternatives rejected:** a flat list with inline reasons (loses the complete case that lets the decision happen without the browser).
**Consequences:** row click selects instead of opening; the owner chose this on 2026-12-22 (OD3).

### D3: Rank from Jira's own fields, in the same request
**Decision:** add `priority`, `duedate`, `updated`; decode `statusCategory`; rule in §2.5.
**Alternatives rejected:** a learned or opaque score (unexplainable); per-issue requests (performance constraint).
**Consequences:** ranking sees only fetched issues; the capped notice says so.

### D4: Freshness shown twice, and staleness never hidden
**Decision:** fetch age in the rail, Jira change time in the detail, a failure inside the budget named quietly, dim status item past budget, "!" when action is needed, no "0" on a first failure. The status item variants are the owner's (OD6, OD7).
**Consequences:** supersedes the first-failure "0" (ledger S-4); a short network drop changes nothing in the menu bar (§8 Q11 keeps that open).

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
**Context:** master-detail-split promises that choosing a row changes only the detail.
**Decision:** E1 reserves its full line budget with a 3-line summary; the popover height is set on open and held while open.
**Alternatives rejected:** height that follows content, which moves the list and the command rail on every selection and can make a double-click land on a different row.
**Consequences:** summaries longer than three lines truncate in the detail, with the full text in the accessibility label and in Jira (ledger S-8).

### D10: Reopen always shows a panel; only a click anchors the popover
**Context:** the status item can be hidden by a notch or a crowded menu bar, and Apple documents no way to detect that (`NSStatusItem.isVisible` stays true; `NSPopover.show` does nothing for a hidden positioning view while `isShown` reports true).
**Decision:** a status item click opens the anchored popover (the click proves the item is on screen); a reopen from Finder or Spotlight always opens the same content in a panel at the top trailing corner of the active screen (§2.1). Spotlight is the keyboard route (A21).
**Alternatives rejected:** a visibility check before anchoring (depends on undocumented behaviour); opening Settings on reopen (does not answer Q1); a global hotkey (deferred, §1).
**Consequences:** one extra container type (`ReopenPanel`) sharing the root view; A21 is verified in phase 1 and on hardware in phase 6, with a contingency in §15.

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

| ID | Owner's current version | Proposal version | Recommendation | Owner status |
| --- | --- | --- | --- | --- |
| S-1 | Click shows an `NSMenu` of grouped issue rows | Click shows the issue window; the menu remains on secondary click for commands | proposal | pending; OD3 and OD4 assume the window but do not confirm it |
| S-2 | Status item shows the total count ("N", "N+") | Needs-you count, nothing at zero, "N+" kept | proposal | owner chose the proposal (OD1); variants in S-19 |
| S-3 | Row click opens the issue in the browser | Click selects; Return, double-click, "Open in Jira" open | proposal | owner chose the proposal (OD3) |
| S-4 | First-ever failed load shows "0" | Mark dimmed with no number ("!" when the cause needs action); the window states the cause | proposal (avoids a false all-clear, owner brief) | owner chose the proposal (OD6) |
| S-5 | Status groups alphabetical | Grouped by status, ordered by stage (in progress, to do, done), "Needs you" first | proposal | pending |
| S-6 | Transition success posts a notification | Shown in place while the window is open; notification only if closed | proposal | pending |
| S-7 | Manual Refresh failure always posts a notification (`708b3ef`) | Revision 2 proposed: shown in the rail while the window is open; notification only if closed | owner's version | owner kept the current version (OD8): a user-clicked Refresh failure always notifies, offline included; the rail also shows it while the window is open |
| S-8 | Summary cut at 50 characters, full text in a hover tooltip | Up to 3 lines in the fixed-height detail, full text in the accessibility label and in Jira; rows truncate by width | proposal | pending |
| S-9 | "Preferences…" | "Settings…" (macOS naming since 13) | proposal; see settings ledger | pending |
| S-10 | "Open Search results", "Create issue" as top-level items | In the More menu | proposal | pending |
| S-11 | `hash` and `project` icons in rows | Kept, in the detail metadata line | unchanged intent | n/a |
| S-12 | "New version available" last | Kept last, in the window, the More menu and the secondary-click menu | unchanged | n/a |
| S-13 | "Refresh" text item in the menu footer | Icon-only "Refresh now" button in the sync rail (⌘R), labelled "Refresh" in attention states; "Refresh" stays a text item in the secondary-click menu | proposal | pending |
| S-14 | "About JiraBar" and "Quit" as top-level footer items | In the More menu and the secondary-click menu | proposal | pending |
| S-15 | "Quit" | "Quit JiraBar" (macOS menu naming) | proposal | pending |
| S-16 | "Open Search results" | "Open search results" (sentence case) | proposal | pending |
| S-17 | "Transition to..." header item above each row's transitions | Removed; the Move button ("Move to…") and the row context menu ("Move to ▸") name the action | proposal | pending |
| S-18 | Nothing is cached across launches (P12) | The last good snapshot is stored on disk in the sandbox container, with no credentials, cleared on sign-out or account change | proposal | owner approved (OD5) |
| S-19 | OD1 taken literally: the count, or the mark alone | "0+" when capped with none found; dim when not verified current; "!" in place of the count when JiraBar needs action (§2.5a) | proposal | owner chose the proposal (OD6, OD7) |
| S-20 | A failed background refresh posts a notification through `NotificationGate` (deduplicated), offline included | Background offline failures never notify; the rail and, past the budget, the dimmed status item carry them; JiraBar refreshes when the network returns. Other background failures notify as today while the window is closed | owner's decision | owner decided (OD8) |
| S-21 | (new behaviour; no current version) an unrecognised priority name never triggers, and the plain mark can show | An unranked priority on your not-done issue makes the count a lower bound ("0+", "N+") and is named in the all-clear | proposal (applies OD6's "verified" rule) | owner chose the proposal (OD12, §8 Q10) |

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
| Cache: no credentials, sandbox container, cleared on sign-out or account change | OD5 | §6.4 |
| Freshness budget never rendered as copy | `STATE-05`, `HON-02` | §4 |

## 13. Build hand-off

**Problem:** When I come out of a task or focus block, I want to see which of my issues needs me now, so I can pick up the right work without opening Jira. (hypothesis)
**Solution:** the status item answers whether to look; the window opens on the first issue that needs you, with its reason, state and an "Open in Jira" action, above the list it came from.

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
| 1 | Fixtures prototype (domain, summary, previews, fixture launch mode; brief in §7.1) | nothing; §8 Q9 to Q11 are built with their recommended answers meanwhile |
| 2 | Pick-the-next-issue slice with real data (JS1 to JS4) | slice 1 and its rendered follow-up critique |
| 3 | Find, Move and markers (JS5, JS6, O7) | slice 2 |

**Test seam:** the developer completes "open the issue that needs me first" from a closed window with no browser search.
**Out of scope:** issue editing beyond transitions, comments, in-app issue creation, notifications for changes, widgets, multiple accounts, history.

## 14. Limitations

- Specification only: no render, so visual, contrast, responsive and render accessibility gates are **blocked**, not passed.
- SF Symbol names are from memory and must be checked in the SF Symbols app (including `circle.fill` for "Changed" and `person.crop.circle.badge.questionmark`). Revision 3 checked on developer.apple.com, 2026-12-22: `NSStatusItem.isVisible` ("returns true even if the status item is temporarily hidden due to insufficient space in the menu bar"), `applicationShouldHandleReopen(_:hasVisibleWindows:)` (sent when "the Finder reactivates an already running application because someone double-clicked it again or used the dock"; Spotlight is not mentioned, hence A21), `NSPopover.show(relativeTo:of:preferredEdge:)` ("If the positioning view is not visible, this method does nothing"), `NSPopover.isShown` (shown "from the point when show(relativeTo:of:preferredEdge:) is invoked"), `NSScreen.main`, `NSScreen.visibleFrame`, `NSPanel.isFloatingPanel`, `NSWindow.hidesOnDeactivate` (true by default for `NSPanel`), `NSWindowDelegate.windowDidResignKey(_:)`, `NSVisualEffectView.Material.popover`, `NWPathMonitor` with `pathUpdateHandler`, `start(queue:)` and `NWPath.Status.satisfied` (macOS 10.14), and `ProcessInfo.arguments`. Whether `NWPathMonitor` reports a usable path before DNS works is not documented (A22). Revision 2 checked `NSMenu.popUp(positioning:at:in:)`, `NSRunningApplication.activate(from:options:)`, `NSApplication.hide(_:)`, `NSWorkspace.frontmostApplication`, `NSApplication.isFullKeyboardAccessEnabled`, `popoverDidClose(_:)` and the `NSCalendarDayChanged`, `NSSystemClockDidChange` and `NSSystemTimeZoneDidChange` notifications. Whether macOS grants the activation hand-back every time (A19), and whether a key-opened menu pre-highlights an item (A20), is not documented.
- Jira facts P17 to P19 were read from Atlassian's published OpenAPI specifications on 2026-12-22 (Cloud platform REST v2 and v3; Jira Software Data Center 12.0.0); P20 (`GET /rest/api/2/myself`) from the Data Center REST v11002 reference on developer.atlassian.com, 2026-12-22. Older Server releases are assumed to match (A17) until a fixture capture confirms it. A 403 answering a transition POST is not documented for Cloud or Data Center; this specification treats it as sign-in rejected on Server (as P16 does for searches) and as "not accepted" on Cloud.
- Row and detail sizes in §2.2 and §2.3 are estimates from the declared type roles, not measurements.
- The job record is a hypothesis from owner interviews; every acceptance check above is labelled hypothesis.
- Cloud search responses carry no total, so Cloud capped copy cannot show a number (A13 in the settings frame).
- Priority names outside the default schemes never trigger "Needs you"; they make the count a lower bound and are named in the all-clear (A5, §8 Q10).
- Self-edits are told apart from others' edits only for issues opened or moved from JiraBar, and only until the window next opens (§2.7.6); anything else needs per-issue changelog requests, which the performance constraint rules out. A colleague's edit to an issue the developer just opened in Jira is not marked either.
- "Needs you" rows show no status name (§2.2 trade-off); the stage symbol, the accessibility label and the detail carry it.

## 15. Revision record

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
