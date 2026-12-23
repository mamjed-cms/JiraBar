# Design: settings window

**Surface id:** `settings`
**Status:** draft (specification only)
**Review status:** revision 5 reviewed 2026-12-22 (`REVIEW.r1.json`, REVISE 101/140; that review is now stale); review packet re-frozen for revision 6 (`REVIEW-PACKET.md`); fresh critique pending
**Updated:** 2026-12-22, revision 6: the review's fixes F1 to F13 and F15 to F18 applied; F14 declined by the owner (OD-Q9); owner decisions OD-Q9 to OD-Q12 recorded. Change record in §12. Revision 5: choosing issues is always visual (owner decisions OD-Q1 to OD-Q8 and OD-S1, `FRAME.md`). A "Start from" menu (four presets and the starred saved filters), nine facets, paste of a Jira link or JQL, "Edit in Jira", and editable JQL only under a collapsed "Advanced" disclosure. The JQL and facets round-trip through pure `Core/` logic with no new storage. Revision 4's Filters | JQL switch, fixed "Assigned to: You" row, Sort by filter, match counts and replace alert are removed.
**Supersedes:** `JiraBar/Views/PreferencesView.swift` hosted by `AppDelegate.openPreferencesWindow`; revision 5 of this file
**Chain:** `.considered/PRODUCT.md` → `.considered/JOBS.md` (hypothesis) → `FRAME.md` → `STRUCTURE.md` → `CONTRACT.md` (sidecar) → this file
**Hand:** `exception-feed`, `overview-and-drill`, `status-first`, `bbc-ceefax-level-one`, `cns-ghj4ft77/0` (skeleton only; native settings conventions own the window)

Behaviour marked `P#` or `R#` traces to `PRODUCT.md`; `OD-*` to the owner decisions in `FRAME.md`; `A#` is a design assumption from `FRAME.md`. Sample values are illustrative.

---

## 1. Design contract

| Field | Contract |
| --- | --- |
| Primary situation | First launch; the issue window reported a rejected token, unreachable site or rejected query; or the list shows the wrong issues (hypothesis arrival state). |
| Glance question | "Is JiraBar connected and syncing my issues?" answered by the status block at the top, before any field. |
| Primary action | **Check connection**: runs the existing credential probe (P11) and one search with the current query (A13), then updates the status block. |
| Choosing issues | Always by picking (OD-Q1): "Start from" fills every facet from a preset or a starred saved filter; the facets adjust it; "Paste" fills it from a Jira link or JQL. Typing JQL is never required; it is possible only under "Advanced" (OD-Q6). |
| Detail destination | Each problem in the status block focuses the field that fixes it. "Edit in Jira" opens the current query in Jira's issue search (P8 route); "Get API token" opens the Atlassian token page (existing link). |
| Freshness promise | The status block reads the same sync state as the issue window: "Last updated {age}" is the last successful fetch, and it stays on E2 in every state except Not set up. A count or a "no issues match" line belongs to the query that sync ran, and is shown only while the stored query is that query; after a change it reads "Your changes apply at the next update". A check result carries its own time ("Connected · 12:04"). Before any check it says "Not checked yet", never "Connected". A saved query reads "Saved" until Jira has checked it, never "Accepted" before that. |
| Platform scope | macOS 26.0+. One window, single pane. Deferred: launch at login, credential removal control, multiple accounts. |
| State inventory | Connection (in precedence order, §3.1): checking, sign-in rejected, access refused (Server), query rejected, site invalid, account not confirmed, not set up, not checked yet, rate limited, failed past budget (offline, can't reach the site, Jira server error), stale, failed within budget, connected (with its count, no issues match, capped, or changes pending), plus refreshing beside any of them and the inline-only Keychain write failed and limit invalid. Query: default, a preset, a saved filter, filters, partly filters, as written, needs a filter, opening an existing query. Save check: saving and checking, accepted, rejected, not checked (offline, can't reach the site, rate limited, not connected, connection not checked, sign-in, server error). Lists: not available yet, waiting for a check, loading, loaded, long, searching, no match, failed, can't reach the site, rate limited, offline, needs sign-in, empty, a choice Jira no longer has. Saved filters: loading, failed, offline, needs sign-in, none starred, a filter in use that is not starred, a filter that is gone, a filter that can't load. Paste: filled, filled partly, used as written, a saved filter link, another site's link, a link with no search, not a Jira link or query, no text on the clipboard. Matrices in §3. |

---

## 2. Layout specification

### 2.1 Window

| Piece | Specification |
| --- | --- |
| Host | `NSWindow` with `styleMask [.titled, .closable]` (minimize and zoom dimmed, per Apple's settings guidance), not resizable, title "JiraBar Settings" (Apple: a settings window without multiple panes is titled "App Name Settings"), `isReleasedWhenClosed = false`, `frameAutosaveName` so its position is remembered. Content: `NSHostingController(rootView: SettingsView(…))` with `sizingOptions = [.preferredContentSize]`. Width 500 pt; height to content, at most the screen's visible height, after which the form scrolls under the fixed status block. |
| Reuse | Existing behaviour (P13): a second open brings the same window forward; `NSApp.activate()` then `makeKeyAndOrderFront`. Closing reschedules the timer and refreshes (P2). |
| Entry points | ⌘, and the gear in the issue window; "Settings…" in the status item's secondary-click menu; the issue window's "Open Settings" buttons (one label for every remedy), each passing a `SettingsField` to focus, and ⌘, while a problem is shown, which focuses the same field. |
| Help | "JiraBar Help" (brief R6) is reached from the issue window's More menu and the status item's secondary-click menu, and opens `https://github.com/mamjed-cms/JiraBar#readme` (owner decision OD10, `menu-bar-popover` `FRAME.md`). This window adds no Help control. |
| Material | macOS 26 system chrome: the title bar, menus and popovers take the system's Liquid Glass material; the grouped `Form` sits on the window background in system section groups; the status block is the form's `safeAreaBar(edge: .top)` with `.scrollEdgeEffectStyle(.hard, for: .top)`, the system's "linear, nearly opaque boundary between pinned controls and scrolling content". No custom glass, blur or tint anywhere (`COMP-19`). |

### 2.2 Zones and order

```
┌────────────────────── JiraBar Settings ──────────────── 500 pt ─┐
│ E1  ✓ Connected to acme.atlassian.net                            │ P0 (.title2 + symbol)
│ E2    12 issues · last updated 2 min ago                         │ P2 (.callout, secondary)
│ E3    (problems only) Update API token ›   Edit query ›          │ P2 (links, blocking order)
╞══════════════════════════════════════════════════════════════════╡ safeAreaBar edge (hard scroll edge effect)
│ Jira site                                                        │ section header (P4)
│  [ Jira Cloud | Self-Hosted / Server ]                           │ E4 P1
│  Site          https:// [acme              ] .atlassian.net      │ saves on Return or focus leaving
├──────────────────────────────────────────────────────────────────┤
│ Sign-in                                                          │
│  Email         [ you@example.com                       ]         │ E5 P1
│  API token     [ ••••••••••••••                        ]         │
│  Saved in your Keychain. Sent only to acme.atlassian.net.        │
│  Generate an API Token in your Atlassian account settings.       │ E6 P3 (link = "Get API token")
│  Connected · 12:04                        [ Check connection ]   │ A1
├──────────────────────────────────────────────────────────────────┤
│ Issues                                                           │ one header; groups 1 to 6
│  Start from                  [ My open issues             ⌃⌄ ]   │ E7.1 A2 (pop-up)      group 1
│  Assigned to                 [ Me | Unassigned | Anyone ]        │ E7.2 (segmented)
│  Status                      [ Unresolved                 ⌃⌄ ]   │ E7.2 (pop-up)
│                                                                  │
│  Projects                    [ Any project                ⌃⌄ ]   │ E7.3 (opens a popover) group 2
│  Issue types                 [ Any type                   ⌃⌄ ]   │ E7.3
│  Priority                    [ Any priority               ⌃⌄ ]   │ E7.3
│                                                                  │
│  Due                         [ Any                        ⌃⌄ ]   │ E7.4 (pop-up)         group 3
│  Watching                                             [ ◯  ]     │ E7.4 (switch)
│  Reported by me                                       [ ◯  ]     │ E7.4
│  Updated in the last 7 days                           [ ◯  ]     │ E7.4
│  Newest updated first.                                           │ group 3 footer (P4)
│                                                                  │ (group 4: E7.5, only when it applies)
│  ✓ Jira accepts this query.                                      │ E7.6 (after a change only)
│                                                                  │
│  From a Jira link or query                         [ Paste ]     │ E10.1 A3 (system PasteButton) group 5
│  Copy a search or saved filter link from Jira, or a JQL          │ always visible
│  query, then click Paste.                                        │
│  Edit in Jira ↗                                                  │ E10.2 A5
│  Opens this search in Jira. JiraBar doesn't see changes you      │
│  make there. To use them, copy the link and click Paste.         │
│  ▸ Advanced                                                      │ E10.3 (collapsed)
│                                                                  │
│  Issue limit                              [ 10 ] issues          │ E8 P2                 group 6
│  “Needs you” checks only the issues shown.                       │
├──────────────────────────────────────────────────────────────────┤
│ Refresh                                                          │
│  Check every                          [ 5 minutes         ⌃⌄ ]   │ E9 P2
└──────────────────────────────────────────────────────────────────┘
```

Each blank line inside "Issues" is the system spacing between two grouped `Section`s; only the first group carries the "Issues" header (OD-Q9: all nine facets visible, grouped by spacing, never disclosed).

Exception rows (E7.5) form group 4, after group 3's footer and before the receipt, one row per exception, only while it applies:

```
│  Saved filter        Team sprint            Remove saved filter  │ E7.5 saved filter in use (A6)
│  Also in your query  sprint in openSprints()                     │ E7.5 partly filters
│                      Sorted by: duedate ASC                      │
│  The filters can't show these. JiraBar keeps them and sends      │
│  them to Jira. Change them under Advanced, below.                │
```

The receipt line (E7.6) after a replacement, with the button that survives later changes until the window closes:

```
│  Now showing “Watching”. Replaced your query:                    │ E7.6 replacement receipt
│  assignee = currentUser() OR reporter = currentUser()            │ (monospaced, wraps, selectable)
│  ORDER BY updated DESC                                           │
│  Saved · checking with Jira…                  Put back query     │ A7
```

When the query cannot be shown as filters, the facet rows E7.2 to E7.4 (the rest of group 1, groups 2 and 3) are replaced by one statement row in group 4, and "Advanced" opens expanded:

```
│ Issues                                                           │
│  Start from                  [ Custom                     ⌃⌄ ]   │ group 1
│                                                                  │
│  ⓘ Your query can't be shown as filters.            Start over   │ E7.5 as written (A9), group 4
│    It uses OR or NOT between conditions. It runs exactly         │
│    as written; edit it under Advanced, below.                    │
│    Start over replaces it with “My open issues”.                 │
│                                                                  │
│  From a Jira link or query                         [ Paste ]     │ group 5
│  …                                                               │
│  ▾ Advanced                                                      │
│    JQL  [ assignee = currentUser() OR reporter = currentUser()   │ E10.3 (monospaced, 3–6 lines)
│          ORDER BY updated DESC                               ]   │
│    This is the query JiraBar sends to Jira. You don't need to    │
│    edit it: the filters write it for you. Leave it empty to      │
│    use “My open issues”.                                         │
```

The Projects popover (Issue types and Priority use the same component):

```
            ┌──────────────────────────────── 300 pt ─┐
            │ 🔍 [ Search projects                  ] │
            │ ✓ Any project                           │  clears every choice
            │ ─────────────────────────────────────── │
            │ ☑ Mobile App                       MOB  │  chosen items first, in the order chosen
            │ ☑ Web Platform                     WEB  │
            │ ─────────────────────────────────────── │
            │ ☐ Android                          AND  │  the rest by name
            │ ☐ Billing                          BIL  │
            │ ☐ …                                     │  list scrolls, up to 360 pt tall
            │ Type to search all projects.            │  Cloud, when more than 100 exist
            └─────────────────────────────────────────┘
```

| Element | Spec |
| --- | --- |
| E1 status block | Not a form section: `StatusSection` (E1 to E3) is the content of `Form { … }.formStyle(.grouped).safeAreaBar(edge: .top) { StatusSection() }` with `.scrollEdgeEffectStyle(.hard, for: .top)` (both macOS 26; Apple: `safeAreaBar` "extends the edge effect of any scroll views affected by the inset safe area"). The form scrolls under it; the bar never scrolls. Horizontal inset matches the form's section groups; 12 pt above E1, 8 pt below the last line. No custom background, divider or blur; if the first render shows scrolled rows legible through the edge effect, give the bar `.background(.windowBackground)` and a bottom `Divider()` instead. Symbol + one sentence, `.title2` (17 pt Regular on macOS, against the 13 pt body and bold 13 pt section headers; macOS has no Dynamic Type, so sizes are fixed). Symbols: connected `checkmark.circle`; not set up or not checked `circle.dashed`; checking small progress; problems use the same rail symbols as the issue window. |
| E2 | `.callout` (12 pt) `.secondary` `.monospacedDigit()`. One line: an optional lead (the synced query's count, "No issues match …", "Your changes apply at the next update", or the state's short cause), then " · last updated {age}" from the shared sync state; in every state except Not set up (§3.1). |
| E3 | `.callout` links, one per problem, ordered by the §3.1 precedence; each sets focus to its field via `@FocusState`. Absent when nothing is wrong. "Edit query" focuses "Start from", or the Advanced field when the query is shown as written. |
| E4 | Segmented picker with the existing labels; Cloud site uses the existing "https:// [org] .atlassian.net" pattern; Server shows "Jira URL". Both site fields are plain `TextField`s that save on Return (`.onSubmit`) or when focus leaves them (`@FocusState`), with no debounce: a half-typed address is never stored while typing (§2.6). |
| E5 | Cloud: Email, API token (`SecureField`). Server: "Sign in with" picker (Personal Access Token, Username & Password), Username (required for basic; for a token, shown as optional with the footnote "Optional. JiraBar uses it to mark which issues are yours when your server doesn't say who is signed in."), Token or Password. The optional username reuses the existing `jiraServerUsername` key, which token sign-in does not send (P20). Keychain note `.footnote`; its `{site}` is the saved site, never text still being typed. Result line + A1 "Check connection" (`.borderedProminent`, default action when focus is in a sign-in field). |
| E6 | Existing help copy and link (Cloud) or existing Server footnotes. |
| E7.1 Start from | `Picker` in its macOS pop-up style. Items: "My open issues", "Reported by me", "Watching", "Recently updated"; a separator; a "Saved filters" section header and the starred filters by name (§2.4); and "Custom", disabled, present only while it is the selection. The selection is the preset or saved filter the builder equals (§2.3); otherwise "Custom". Choosing an item replaces the whole builder state (A2). |
| E7.2 | "Assigned to": segmented `Picker` with "Me", "Unassigned", "Anyone". "Status": pop-up with "Unresolved", a separator, "To do", "In progress", "Done", a separator, "Any status". |
| E7.3 | "Projects", "Issue types", "Priority": a bordered button the same height and width as the pop-ups beside it, showing the selection summary and a `chevron.up.chevron.down` symbol, which opens the multi-select popover (§2.4). Summary: "Any project" / "Any type" / "Any priority" when nothing is chosen; one name; two names joined by ", "; or "{first} and {n} more". The full list is the button's tooltip and accessibility value. |
| E7.4 | "Due": pop-up with "Any", a separator, "Overdue", "Next 7 days"; while "Next 7 days" is chosen, the footnote "Includes overdue issues." sits under it (OD-Q8). "Watching", "Reported by me", "Updated in the last 7 days": `Toggle` in switch style. |
| E7.5 | Exception rows (§3.2), group 4 of the Issues section, `.footnote` weight except their labels; monospaced text for JQL conditions, selectable and wrapping, never truncated. |
| E7.6 | The query receipt: the one place every receipt for a change made in this window appears (a "Start from", paste or "Start over" replacement and what it replaced, §3.3 and §3.5; "Put back query" and its result; Jira's check). `.footnote` lines with a small symbol, as the footer of group 4 (or of group 3 when group 4 is absent), directly above the paste row; present only after a change in this window. Replaced query text is monospaced, selectable and wrapping, never cut. "Put back query" (A7) trails its last line. |
| E8 | Row label "Issue limit"; trailing integer field, 60 pt wide, followed by the word "issues"; footnote states the consequence (`CONT-06`). Stored to the existing `maxResults` string key; invalid input is not saved. |
| E9 | Row label "Check every"; trailing pop-up with the existing values 1, 5, 10, 15, 30 minutes. |
| E10.1 | Row label "From a Jira link or query", trailing SwiftUI `PasteButton(payloadType: String.self)` (macOS 13+), which reads the clipboard only when clicked. It is a user-originated paste, so it never raises the macOS pasteboard access alert (Apple, `NSPasteboard.AccessBehavior`: access "both user originated and paste related will always be allowed"). On macOS the system does not dim it for an empty clipboard (Apple: it validates "on iOS, but not on macOS"), and its handler is called only with at least one string (A40). Footnote, always visible: "Copy a search or saved filter link from Jira, or a JQL query, then click Paste." Paste receipts show in E7.6 (§3.5), never in place of the footnote. |
| E10.2 | "Edit in Jira" link button with the `arrow.up.forward.app` symbol; opens `searchResultsURL(jql: DefaultQuery.effective(jql))` (the existing P8 route) in the default browser. Footnote: "Opens this search in Jira. JiraBar doesn't see changes you make there. To use them, copy the link and click Paste." |
| E10.3 | `DisclosureGroup("Advanced")`, collapsed each time Settings opens, expanded at open only when the query is shown as written. Inside: label "JQL", `TextField(axis: .vertical)`, `lineLimit(3...6)`, `.body.monospaced()`, autocorrection, spelling, smart quotes, smart dashes and text replacement off; its value is the query JiraBar sends, `DefaultQuery.effective(jql)` (the default query when `jql` is empty); footnote "This is the query JiraBar sends to Jira. You don't need to edit it: the filters write it for you. Leave it empty to use “My open issues”." While the field has focus, a second footnote line: "The filters update when you finish editing." |

Spacing uses the grouped form's system metrics; no custom paddings beyond the 4 / 8 / 12 / 16 pt tokens shared with the issue window. Row labels are leading-aligned by the grouped form; controls trail, on every row (`COMP-17`).

**Grouping in the Issues section (OD-Q9).** All nine facets stay visible; density is handled by grouping and spacing only, with no disclosure. The section is six consecutive grouped `Section`s under the one header "Issues": (1) "Start from", Assigned to, Status, the three rows every preset sets; (2) Projects, Issue types, Priority, the lists loaded from Jira; (3) Due and the three switches, with the builder's footnote as its footer; (4) the exception rows, only when they apply, with the receipt E7.6 as its footer; (5) the ways in from Jira: paste, "Edit in Jira", "Advanced"; (6) the issue limit. Groups hold 3, 3, 4, up to 3, 3 and 1 rows. The system's inter-section spacing separates them; nothing is added between rows.

### 2.3 The builder

**Facets (OD-Q2) and the JQL each writes.** Clauses are written in this order, joined with ` AND `, then ` ORDER BY ` and the sort. Defaults are in bold.

| # | Facet | Choices | JQL clause | Source |
| --- | --- | --- | --- | --- |
| 1 | Saved filter (set only by "Start from" or paste) | **none** | none | |
| | | a starred filter | `filter = <id>` | OD-Q4, P25, P27 |
| 2 | Assigned to | **Me** | `assignee = currentUser()` | P27 |
| | | Unassigned | `assignee is EMPTY` | P27 |
| | | Anyone | none | |
| 3 | Status | **Unresolved** | `resolution = Unresolved` | P27, A26 |
| | | To do | `statusCategory = "To Do"` | P24 (Data Center); A39 (Cloud) |
| | | In progress | `statusCategory = "In Progress"` | P24 (Data Center); A39 (Cloud) |
| | | Done | `statusCategory = Done` | P24 |
| | | Any status | none | OD-Q3 |
| 4 | Projects | **any** | none | |
| | | one or more | `project = "ABC"` or `project in ("ABC", "MOB")`, by key | P21, P27, A30, A31 |
| 5 | Issue types | **any** | none | |
| | | one or more | `type = "Bug"` or `type in ("Bug", "Story")`, by name | P22, P27, A31, A34 |
| 6 | Priority | **any** | none | |
| | | one or more | `priority = "High"` or `priority in ("Highest", "High")`, by name | P23, P27, A31, A34 |
| 7 | Due | **Any** | none | |
| | | Overdue | `duedate < startOfDay()` | P27, A25, A29 |
| | | Next 7 days | `duedate <= endOfDay("+7d")` (overdue included) | OD-Q8, A25, A29 |
| 8 | Watching | **off** / on | none / `watcher = currentUser()` | P27 |
| 9 | Reported by me | **off** / on | none / `reporter = currentUser()` | P27 |
| 10 | Updated in the last 7 days | **off** / on | none / `updated >= "-7d"` (quoted, as the references direct) | P27, OD-Q2 |
| 11 | Conditions the filters cannot show (kept from a stored or pasted query) | none | each condition as written, in its original order | OD-Q6 |
| — | Sort (no control, OD-Q11) | newest updated first | `ORDER BY updated DESC`, or a sort kept as written | OD-Q3, OD-Q11 |

Values in lists are always double-quoted, with `\` and `"` escaped by a backslash (A31). The defaults write exactly `DefaultQuery.myOpenIssues`: `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC` (OD-Q3, OD-Q7), and are stored as `""` (OD-S1).

**A query must restrict something (OD-Q12, P26), on Cloud and on Server/Data Center alike.** When every facet is at its "any" value, no saved filter is set and nothing is kept, the builder writes nothing and shows the "needs a filter" row (§3.2). A query typed under Advanced with no condition is not saved either (§2.5).

**Presets (OD-Q3).** Each is a complete builder state; choosing one replaces every facet.

| Preset | Assigned to | Status | Due | Watching | Reported by me | Updated in the last 7 days | Writes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| My open issues (default) | Me | Unresolved | Any | off | off | off | `""` (runs `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC`) |
| Reported by me | Anyone | Unresolved | Any | off | on | off | `resolution = Unresolved AND reporter = currentUser() ORDER BY updated DESC` (OD-Q10) |
| Watching | Anyone | Unresolved | Any | on | off | off | `resolution = Unresolved AND watcher = currentUser() ORDER BY updated DESC` (OD-Q10) |
| Recently updated | Me | Any status | Any | off | off | on | `assignee = currentUser() AND updated >= "-7d" ORDER BY updated DESC` |

Projects, Issue types and Priority are empty and no saved filter is set in every preset.

**Saved filters (OD-Q4).** Choosing a starred filter from "Start from" sets the state to that filter alone: saved filter set, Assigned to "Anyone", Status "Any status", every other facet at its default, which writes `filter = <id> ORDER BY updated DESC`, so the list shows the filter's own issues. The facets can then narrow it (for example `filter = 10100 AND assignee = currentUser() ORDER BY updated DESC`); "Start from" then reads "Custom" and the saved-filter row (E7.5) keeps the filter visible with "Remove saved filter".

**"Start from" selection.** The pop-up shows a preset's name when the builder state equals that preset exactly, a saved filter's name when the state equals that filter alone, and "Custom" otherwise (including any state with kept conditions or a kept sort).

### 2.4 Lists loaded from Jira

Every request goes through `JiraEndpoints` to the configured host with the existing auth headers (P14), closure-based (`AGENTS.md`). Lists load in parallel only for a checked connection (`ConnectionGate`, §2.6, §6): when Settings opens with a site and credential that a "Check connection" or a sync has succeeded with, after a successful "Check connection", and when the network returns or a rate-limit wait ends. A change to the site or the credential never loads them by itself; until the next successful check they show "Check the connection to load {noun}." (§3.4). They live only while the window is open (P12).

| List | Cloud (REST v3) | Server / Data Center (REST v2) | Order and de-duplication |
| --- | --- | --- | --- |
| Projects | `GET /rest/api/3/project/search?orderBy=name&maxResults=100`; when `isLast` is false, typing in the search field runs `query=<text>` 300 ms after the last keystroke; chosen keys not on the first page are fetched with `keys=` (up to 50) so their names show; a 404 means no project matches (P21, A35) | `GET /rest/api/2/project`, once, filtered locally (P21, A35) | by name; key shown trailing in secondary text |
| Issue types | `GET /rest/api/3/issuetype` (P22) | `GET /rest/api/2/issuetype` (P22) | by name; one row per name, case-insensitive (A34) |
| Priority | `GET /rest/api/3/priority/search?maxResults=50`, following pages until `isLast` (P23) | `GET /rest/api/2/priority` (P23) | Jira's order; one row per name (A34) |
| Saved filters | `GET /rest/api/3/filter/favourite` (P25) | `GET /rest/api/2/filter/favourite` (P25) | by name |
| A saved filter in use but not starred | `GET /rest/api/3/filter/{id}` for its name (P25) | `GET /rest/api/2/filter/{id}` (P25) | — |

Status choices are fixed (OD-Q2), so `/statuscategory` (P24) is not requested.

**Multi-select popover** (Projects, Issue types, Priority). Opens from the row button, arrow toward the button, 300 pt wide, list up to 360 pt tall. A system search field leads (always for Projects; for the other two only when the list has more than 12 items), focused when the popover opens. Then an "Any {noun}" row, checked when nothing is chosen, which clears every choice; then the chosen items in the order chosen; then the rest. Each row is a checkbox: name, and for projects the key in secondary text. Every toggle writes the query at once (OD-S1). The popover closes with Esc, Return, a click outside, or the row button; focus returns to the row button. A value read from a stored or pasted query is matched to the list by key, then name, then id (projects) or by name, then id (issue types, priorities), and is written back as it was read, so reading never changes what a condition means. A chosen value that the loaded list does not contain stays listed and checked, marked "not found on {site}", so it can be removed.

### 2.5 Ways in from Jira: paste, Edit in Jira, Advanced (Issues section, group 5)

**Paste (OD-Q5).** Clicking "Paste" delivers the clipboard text to JiraBar, which uses the first string, trims it, and reads it locally (`PastedSearch`, §6); the link is never fetched (A33). With no text on the clipboard the system calls nothing (A40); the always-visible footnote says what to copy.

| The clipboard holds | Result |
| --- | --- |
| A link on the configured site with a `jql` (or `jqlQuery`) parameter | That JQL is read like a stored query (§2.6) and replaces the query |
| A link on the configured site with a positive `filter` id and no `jql` | The builder becomes that saved filter alone (§2.3) |
| Text that is not a link and that `JQLClauses` reads whole as JQL: balanced quotes and brackets, conditions joined only by `AND`, `OR` or `NOT`, an optional `ORDER BY`, and at least one condition of the form field, operator, value, whose field is an identifier (letters, digits, `_` or `.`, a double-quoted field name, or `cf[<n>]`) and whose operator is a JQL operator (`=`, `!=`, `~`, `!~`, `<`, `<=`, `>`, `>=`, `in`, `not in`, `is`, `is not`, `was`, `was in`, `was not`, `was not in`, `changed`) | Read as JQL and replaces the query |
| Text that is only white space | Nothing changes; §3.5 "No text on the clipboard" |
| A link on another host, or on this host under another path than the configured Server URL | Nothing changes; §3.5 copy |
| A link on the configured site with neither parameter (an issue, a board) | Nothing changes; §3.5 copy |
| Anything else, including prose that only contains words such as "is", "in" or "was" ("the build is in review") | Nothing changes; §3.5 "Not a Jira link or query" |

Every paste receipt, including the ones that change nothing, shows in E7.6, directly above the paste row (§3.5).

**Edit in Jira.** Opens the effective query in Jira's search, `<base>/issues?jql=<encoded>` (P8 route), including a `filter = <id>` clause when one is set. Nothing comes back automatically; the footnote says to paste the link back.

**Advanced (OD-Q6).** The field shows the query JiraBar sends, `DefaultQuery.effective(jql)`: the stored text as it is (opening never rewrites it), which after any change is the builder's generated text. Typing does not save; the text saves when editing finishes (below), and closing the window finishes editing, so a half-typed or unrestricted query is never stored mid-edit. The facets do not change while the field has focus; when focus leaves the field (Tab, a click elsewhere, or Return; Option-Return inserts a line break), the text is read again (§2.6) and the builder shows the result: filters, partly filters, or as written. Emptying the field stores `""`, which is "My open issues" (OD-Q7). Text with no condition (only an `ORDER BY`, for example `ORDER BY created DESC`) is not saved (OD-Q12): the field keeps the typed text, the "needs a filter" row (§3.2) says "Not saved", and the stored query stays as it was.

### 2.6 Storage and the save check (OD-S1)

The builder has no key of its own and nothing is encoded in the query. Every state is read from, and written to, the existing `jql` string by pure `Core/` logic.

| Moment | Rule |
| --- | --- |
| Settings opens | Read the stored `jql` (§6 reader). Empty or white space reads as the defaults (OD-Q7). The result is filters, partly filters (the conditions and sort the filters cannot show are kept and listed), or as written. Opening never writes. |
| An existing user's stored query, first open after this change | The same rule; there is no migration step. A query that maps opens as filters; one that partly maps opens as filters with the "Also in your query" row; one that does not map opens as written with Advanced expanded. Nothing is rewritten until the person changes something. |
| A facet changes | Write the generated text at once, or `""` when the state equals the defaults. Kept conditions and a kept sort are written back unchanged. When the state restricts nothing, write nothing (OD-Q12). |
| "Start from", paste, or "Start over" | Push the stored text from before the change onto the window's replacement history (`ReplacementHistory`, view state, never stored), replace the whole state, write as above, and show a receipt in E7.6 that names what it replaced: the preset's or saved filter's name when the replaced state had one ("Replaced “Recently updated”."), otherwise the replaced query in full ("Replaced your query: {full text}"), never cut. |
| "Put back query" | Pop the most recent entry of the replacement history, write that text back exactly, and read it again; any facet changes made since that replacement are discarded, and the receipt says so by showing the text it put back. The button stays, through later facet changes, until the history is empty or the window closes. |
| Advanced text committed | Store the typed text as typed (`""` when it reads as the defaults), then read it again. Text with no condition is not stored (OD-Q12, §2.5). |
| Site, Jira URL or credential saved | The site fields save on Return or when focus leaves them (§2.2 E4); secrets save to the Keychain on change, as today. Any saved change to the site, the account or the secret marks the connection unchecked (`ConnectionGate`, §6). While it is unchecked, nothing automatic goes to the site: no facet list, no saved-filter name, no save check, no identity probe, and no timer refresh while Settings is open. "Check connection" is the one request a change allows; when it succeeds, the connection is checked again and the lists load. Closing the window runs the close refresh as today (P2). |
| Save check | One second after the last write, run one search with the saved query and `maxResults=1` (A36), through the same client as "Check connection" (A13), only while the connection is checked; otherwise the receipt says it waits for the check (§3.3). While Jira has asked JiraBar to slow down (429, P28), it waits until the `Retry-After` time (A41). The result shows in the receipt (§3.3) and counts as the latest check of the query part of the status block. It never shows a count (owner). |
| A sync finishes | The shared sync state records, in memory, the effective query text that search ran (`SyncState.syncedQuery`). The status block shows a count, "No issues match" or "Showing the first {n} issues" only while `DefaultQuery.effective(jql)` equals that text; otherwise E2 reads "Your changes apply at the next update · last updated {age}" until a sync with the stored query finishes (§3.1). No sync is started by a query change (P2: the timer and the window's close run it). |

---

## 3. State matrix

### 3.1 Connection

**Precedence.** E1 shows the first state that holds, in the order of the first column. It mirrors the issue window's order (`menu-bar-popover` §3: action needed, then unconfigured, then failed past budget, stale, failed within budget, fresh) and places this window's own states around it. Action-needed results (2a to 2d) belong to the site and credential they were found with; a saved change to either clears them and the state becomes Not checked yet (4). "Refreshing" adds progress to E2 in states 2 to 9 without changing E1. Capped's inline line combines with any state. Limit invalid and Keychain write failed are inline only and never change E1. E3 lists one link per problem that holds, in the same order.

**E2 in every state but Not set up** ends with "last updated {age}" (R1, R4), the last successful fetch from the shared sync state; before any successful sync since launch, with no cached snapshot, it ends "not updated yet". The freshness budget behind states 6 to 8 is the issue window's (`FreshnessPolicy`, OD11); no budget value is ever shown. **E2's lead** in states 6 to 9 is the first that holds: (a) when the synced query is unknown (a snapshot restored from the cache, before the first sync), no lead; (b) when `DefaultQuery.effective(jql)` differs from `SyncState.syncedQuery`, "Your changes apply at the next update"; (c) 0 issues, "No issues match “{name}”", where {name} is the "Start from" name the synced query reads as (a preset or saved filter), or "No issues match these filters" when it reads as Custom or as written; (d) capped, "Showing the first {n} issues"; (e) "{n} issues" ("1 issue"). A count or name is never taken from the current "Start from" value, and never shown for a query no sync has run (`HON-01`).

| # | State | Trigger | E1 / E2 / E3 | Inline (beside the field) | A1 Check connection |
| --- | --- | --- | --- | --- | --- |
| 1 | Checking | check in flight | progress "Checking {site}…" / "Last updated {age}" | none | label "Checking…", same width, repeats ignored |
| 2a | Sign-in rejected | 401, or a Server response with `X-AUSERNAME: anonymous` (P11, P19) | "Jira didn't accept this {credential}" / "Last updated {age}" / E3 "Update {credential}" | under the token field: "Jira didn't accept this {credential}." then, on Cloud, "Check the email, or paste a new token."; on Server, "Paste a new one." | enabled |
| 2a | Access refused (Server) | 403 | "Jira refused access" / "Last updated {age}" / E3 "Update {credential}" | under the token field: "Jira refused access. Check the account and its permissions." | enabled |
| 2b | Query rejected | 400 with `errorMessages` (P16), from a sync, "Check connection" or the save check | "Jira couldn't run your query" / "Last updated {age}" / E3 "Edit query" | the receipt (§3.3) with Jira's message | enabled |
| 2c | Site invalid (Cloud) | org name fails the letters, digits and hyphens rule (P14) | "The site name isn't valid" / "Last updated {age}" / E3 "Check site" | "Site names use letters, numbers and hyphens only." | enabled; explains on press |
| 2c | Site invalid (Server) | not an http or https address with a host, or has a query or fragment (`JiraEndpoints`) | "The Jira URL isn't valid" / "Last updated {age}" / E3 "Check site" | "Enter the full address, starting with https:// or http://." | enabled; explains on press |
| 2d | Account not confirmed | probe and search succeed, but JiraBar cannot tell who is signed in (`menu-bar-popover` §2.5: Cloud `/myself` without an `accountId`; Server with no `X-AUSERNAME`, no username and `/rest/api/2/myself` failing) | `person.crop.circle.badge.questionmark` "Connected, but JiraBar can't tell which issues are yours" / "{lead} · last updated {age}" / E3 "Add username" (Server token) or "Update {credential}" (Cloud, Server basic) | Server token: under Username, "Your Jira server doesn't say who is signed in with this token. Add your Jira username so JiraBar can mark your issues."; otherwise under the token field, "Jira didn't say which account this {credential} belongs to. Check it, or paste a new one." | enabled; a check after adding the username re-runs the identity check |
| 3 | Not set up | site or credential missing; on Server the placeholder default `https://jira.example.com` counts as a missing site (the same rule as the issue window). An empty query is not missing: it runs "My open issues" (OD-Q7). | `circle.dashed` "Not connected yet" / "Add {missing parts} below." where missing parts lists "your Jira site" and the credential (no age) / E3 links per missing part | none until the field is left empty after editing | enabled; on press names the empty fields |
| 4 | Not checked yet | the site, account or secret was saved with a change since the last successful check or sync (`ConnectionGate`), or values are present and nothing has succeeded with them | `circle.dashed` "Not checked yet" / "Check the connection to use these settings · last updated {age}" | none | enabled; the only request a change allows (§2.6) |
| 5 | Rate limited | 429 (P28) from a sync, "Check connection", a list or the save check, until its `Retry-After` time (A41) | `clock` "Jira asked JiraBar to slow down" / "Trying again at {time} · last updated {age}" | none; the lists and the save check wait (§3.3, §3.4) | enabled; pressed before {time}, it sends nothing and its result line reads "Jira asked JiraBar to slow down. Trying again at {time}." |
| 6 or 8 | Offline | no network; 6 when the last success is older than the budget, 8 when inside it | `wifi.slash` "You're offline" / "JiraBar checks again when you're back online · last updated {age}" (automatic recovery, `menu-bar-popover` §2.7.3) | none | enabled; result "Offline · {time}" |
| 6 or 8 | Site unreachable | DNS failure, connection failure or timeout: one class, retryable (`SyncFailure.unreachable`); 6 or 8 by the budget, as above | "Can't reach {site}" / "Last updated {age}" / E3 "Check site" | under the site field: "JiraBar couldn't reach this address. Check it, or your connection." | enabled; result "Can't reach {site} · {time}" |
| 6 or 8 | Jira server error | 5xx; 6 or 8 by the budget | "Jira returned an error ({code})" / "Last updated {age}" | result line "Jira returned an error ({code}) · {time}" | enabled |
| 7 | Stale | the last success is older than the budget and the latest attempt did not fail (for example after sleep, before the wake refresh) | `clock` "JiraBar hasn't updated recently" / "{lead} · last updated {age}" | none | enabled |
| 9 | Connected | probe and search succeed, or a sync succeeds, with the current site and credential | `checkmark.circle` "Connected to {site}" / "{lead} · last updated {age}" (lead (e): "12 issues · last updated 2 min ago") | result line "Connected · {time}" after a check | enabled |
| 9 | Changes pending | Connected, and the stored query differs from the synced query (lead (b)) | "Connected to {site}" / "Your changes apply at the next update · last updated {age}" | none (the receipt, §3.3, carries Jira's check of the new query) | enabled |
| 9 | No issues match | the synced query is the stored one and returned 0 issues (lead (c)) | "Connected to {site}" / "No issues match “{name}” · last updated {age}", or "No issues match these filters · last updated {age}" | none | enabled |
| 9 | Capped | the synced query is the stored one and more match than the limit (P3, lead (d)) | "Connected to {site}" / "Showing the first {n} issues · last updated {age}" | under the limit: "More issues match than JiraBar shows. Raise the limit to see more." | enabled |
| — | Refreshing | a sync in flight (timer, window close, network return) | E1 unchanged / small progress and "Updating… · last updated {age}" | none | enabled |
| — | Limit invalid | not a whole number of 1 or more (A14) | unchanged | "Enter a whole number of 1 or more." (last valid value stays saved) | enabled |
| — | Keychain write failed | `CachedSecret.set` returns false | unchanged | under the token field: "Couldn't save the {credential} to your Keychain. Try again." | enabled |

### 3.2 How the query reads (E7)

| Reading | When | Start from | Facet rows | Exception row (E7.5) | Advanced at open |
| --- | --- | --- | --- | --- | --- |
| Default | `jql` empty or white space, or text that reads as the defaults (OD-Q7) | "My open issues" | the defaults | none | collapsed |
| A preset | the state equals a preset | its name | that preset's values | none | collapsed |
| A saved filter | the state is one saved filter alone | the filter's name | Anyone, Any status, the rest default | "Saved filter" row: the filter's name, "Remove saved filter" | collapsed |
| Filters | every condition maps to a facet | "Custom" | the values read | the saved-filter row if a filter is set | collapsed |
| Partly filters | at least one condition maps and at least one condition, or the sort, does not | "Custom" | the values read | "Also in your query" with each kept condition as written, one per line, and "Sorted by: {sort}" when a sort is kept; footnote "The filters can't show these. JiraBar keeps them and sends them to Jira. Change them under Advanced, below." | collapsed |
| As written | the query uses OR or NOT between conditions; or none of its conditions maps; or JiraBar can't read it (unbalanced quotes or brackets) | "Custom" | replaced by the statement row | `info.circle` "Your query can't be shown as filters." then the reason: "It uses OR or NOT between conditions." / "None of its conditions match a filter." / "JiraBar can't read it." then "It runs exactly as written; edit it under Advanced, below." and "Start over replaces it with “My open issues”." with the "Start over" button (A9) | expanded |
| Needs a filter | the state restricts nothing, or text committed under Advanced has no condition (OD-Q12; Cloud and Server alike) | "Custom" | the values chosen | `exclamationmark.triangle` "Choose at least one filter. JiraBar doesn't search every issue at once." then "Not saved. JiraBar keeps showing the issues from before this change." | unchanged |

A saved filter that is in use but not starred shows its name from `GET /filter/{id}` and, under it, "Not in your starred filters." When that request fails, the saved-filter row shows "Saved filter {id}" and, under it, one line by cause (`SyncFailure`, one class per cause):

| `GET /filter/{id}` answers | Under "Saved filter {id}" | Button |
| --- | --- | --- |
| Cloud 400 (P25: not found, or the user cannot view it); a Server 404, only if phase 1 fixtures show Server answering one | "Jira can't find this filter. It may have been deleted, or it's no longer shared with you." | "Remove saved filter" |
| 401 or 403 | "Jira didn't accept your sign-in, so this filter's name can't load. Fix it under Sign-in." (the §3.4 needs-sign-in copy) | "Remove saved filter" |
| no network | "You're offline. The name loads when you're back online." (reloads automatically) | "Remove saved filter" |
| DNS, connection failure or timeout | "Can't reach {site}, so this filter's name can't load." | "Try again" (A8), "Remove saved filter" |
| 5xx | "Couldn't load saved filter {id} from {site} ({code})." | "Try again" (A8), "Remove saved filter" |
| 429 | "Jira asked JiraBar to slow down. Trying again at {time}." (reloads automatically) | "Remove saved filter" |
| any other answer on Server (P25 documents only 200 and 401 there) | "Couldn't load saved filter {id} from {site}." | "Try again" (A8), "Remove saved filter" |

Only the first row says the filter may be gone. Jira's own message also appears in the receipt when the save check runs.

### 3.3 The save check receipt (E7.6)

| State | Trigger | Receipt |
| --- | --- | --- |
| None | Settings just opened; nothing changed yet | no line |
| Saving and checking | a write happened; the check is pending or in flight | small progress, "Saved · checking with Jira…" |
| Accepted | the check search answers 200 | `checkmark.circle` "Jira accepts this query." |
| Rejected | the check search answers 400 | `exclamationmark.triangle` "Jira didn't accept this query: {Jira's first message}" and, when there are more, " (and {n} more)", with every message as the tooltip and accessibility value (A38); E1 shows "Jira couldn't run your query" with E3 "Edit query" |
| Not checked: offline | no network | `wifi.slash` "Saved. JiraBar checks it with Jira when you're back online." (and runs the check then) |
| Not checked: can't reach the site | DNS failure, connection failure or timeout (`SyncFailure.unreachable`, the same class as §3.1 and §3.4) | "Saved. JiraBar couldn't reach {site}, so Jira hasn't checked it." (checks again at the next change or a successful "Check connection") |
| Not checked: rate limited | 429 (P28) | `clock` "Saved. Jira asked JiraBar to slow down; it checks this at {time}." (and runs the check then, A41) |
| Not checked: not connected | site or credential missing | "Saved. Jira checks it once JiraBar is connected." |
| Not checked: connection not checked | the site or credential changed and no check has succeeded since (§2.6) | "Saved. Jira checks it after you check the connection." |
| Not checked: sign-in | 401 or 403 | "Saved. Jira can check it once your sign-in works." (the sign-in state in §3.1 carries the fix) |
| Not checked: server error | 5xx | "Saved. Jira couldn't check it right now ({code})." ({code} is the HTTP status; there is no code for any other failure) |
| Not saved | the state restricts nothing | no receipt; the "needs a filter" row (§3.2) says it |

A replacement receipt ("Start from", paste, "Start over") comes first, then the check result on its own line. It names what it replaced: "Now showing “{name}”." then "Replaced “{previous name}”." when the replaced state was a preset or saved filter, or "Replaced your query:" followed by the replaced query's full text otherwise, monospaced, wrapping and selectable, never cut. "Start over" reads "Now showing “My open issues”. Replaced your query:" with the full text. "Put back query" (A7) trails the "Replaced …" line. That line and the button stay in E7.6 through later facet changes, above the latest check result and always naming the query the button restores (the most recent entry of the replacement history), until the window closes or nothing is left to put back. After it is pressed: "Put back your previous query:" with the text it put back, then the check result; the button stays while older replacements remain. Its accessibility label is "Put back previous query" and its hint "Restores the query shown above." (`ACT-05`, §5).

### 3.4 Lists (Projects, Issue types, Priority, Saved filters)

`{noun}` is "projects", "issue types", "priorities" or "saved filters".

| State | Trigger | Row button or menu item | Inside the popover (or as a disabled menu item for saved filters) |
| --- | --- | --- | --- |
| Not available yet | no site or credential | shows the current choices (from the stored query) | "Add your Jira site and sign in to choose {noun}." |
| Waiting for a check | the site or credential changed and no check has succeeded since (§2.6); nothing is requested | current choices | "Check the connection to load {noun}." |
| Loading | request in flight | current choices | small progress, "Loading {noun}…"; chosen items stay listed and can be unchecked |
| Loaded | 200 with items | current choices | the list |
| Long | Cloud projects with more than the first 100 | current choices | footer "Type to search all projects." |
| Searching | Cloud project search in flight | current choices | small progress beside the search field, "Searching…" |
| No match | search finds nothing (a Cloud project search 404 counts, P21) | current choices | "No {noun} match “{text}”." |
| Failed | 5xx | current choices | "Couldn't load {noun} from {site} ({code})." and "Try again" (A8) |
| Can't reach the site | DNS failure, connection failure or timeout (`SyncFailure.unreachable`, as in §3.1) | current choices | "Can't reach {site}, so {noun} can't load." and "Try again" (A8) |
| Rate limited | 429 (P28) | current choices | "Jira asked JiraBar to slow down. Trying again at {time}." (reloads then, A41; Cloud project search waits too) |
| Offline | no network | current choices | "You're offline. The list loads when you're back online." (reloads automatically) |
| Needs sign-in | 401 or 403 | current choices | "Jira didn't accept your sign-in, so {noun} can't load. Fix it under Sign-in." |
| Empty | 200 with no items | current choices | projects: "This account can't see any projects on {site}."; issue types: "Jira returned no issue types for this account."; priorities: "Jira returned no priorities."; saved filters: "No saved filters. Star a filter in Jira to list it here." |
| A choice Jira no longer has | a chosen value is not in the loaded list | the value as written | the value, checked, with "not found on {site}"; Jira's check names the problem when it rejects the query |

### 3.5 Paste receipts (shown in E7.6, directly above the paste row)

The paste row's footnote stays visible in every state below. Every paste that changes the query is a replacement: its receipt is followed by the "Replaced …" line and "Put back query" (§3.3).

| State | Receipt |
| --- | --- |
| Filled | "Filled the filters from your link." or "…from your query." then the "Replaced …" line and "Put back query" |
| Filled partly | "Filled the filters from your link. 1 condition the filters can't show is kept and listed above." (plural: "{n} conditions … are kept") then the "Replaced …" line and "Put back query" |
| Used as written | "Used the query from your link as written. It can't be shown as filters, so it's open under Advanced, below." (for raw JQL: "Used your query as written. …") then the "Replaced …" line and "Put back query" |
| A saved filter link | "Now showing saved filter “{name}”." (or "saved filter {id}" until its name loads) then the "Replaced …" line and "Put back query" |
| Another site's link | "This link is for {host}, not {site}. Nothing changed." For a saved filter link: "This saved filter is on {host}, not {site}. Nothing changed." Nothing is sent to {host} (P14). |
| A link with no search | "That link doesn't contain a search. Copy the link from Jira's search results or a saved filter. Nothing changed." |
| Not a Jira link or query | "That doesn't look like a Jira link or a JQL query. Nothing changed." |
| No text on the clipboard | "There's no text on the clipboard. Copy a link or query from Jira, then click Paste. Nothing changed." Shown when the system delivers only empty or white-space text. When the clipboard holds no text at all, the system does not call JiraBar (A40), so nothing can be shown; the footnote, always visible, says what to copy (`ACT-17`). |
| After "Put back query" | "Put back your previous query:" with its full text (§3.3) |

### 3.6 Extremes

| Extreme | Treatment |
| --- | --- |
| Zero | no projects, types, priorities or saved filters: §3.4 Empty; no issues match: §3.1 |
| One | singular copy: "1 condition … is kept"; summary shows the one name |
| Many | summaries "{first} and {n} more"; the popover scrolls |
| Very many | Cloud projects page and search (A35); Server filters one large list locally |
| Null | a project without a name shows its key; a filter `GET` that fails shows "Saved filter {id}" |
| Very long strings | names truncate in the middle on the row button, with the full text as tooltip and accessibility value; kept conditions, Jira's messages and a replaced query's full text in E7.6 wrap and never truncate |

---

## 4. Copy

`{credential}` follows the issue window: "email and API token" (Cloud), "personal access token" (Server PAT), "username and password" (Server basic).

| Kind | Final copy |
| --- | --- |
| Section headers | "Jira site", "Sign-in", "Issues", "Refresh" |
| Field labels | "Site" (Cloud), "Jira URL" (Server), "Email", "API token", "Sign in with", "Username", "Token", "Password", "Start from", "Assigned to", "Status", "Projects", "Issue types", "Priority", "Due", "Watching", "Reported by me", "Updated in the last 7 days", "Saved filter", "Also in your query", "From a Jira link or query", "JQL", "Issue limit" (suffix "issues"), "Check every" |
| Choices | Start from: "My open issues", "Reported by me", "Watching", "Recently updated", "Saved filters" (section), "Custom". Assigned to: "Me", "Unassigned", "Anyone". Status: "Unresolved", "To do", "In progress", "Done", "Any status". Due: "Any", "Overdue", "Next 7 days". Lists: "Any project", "Any type", "Any priority". |
| Buttons and links | "Check connection", "Checking…", "Get API token", "Paste", "Edit in Jira", "Advanced", "Remove saved filter", "Put back query" (accessibility label "Put back previous query"), "Try again", "Start over" |
| Status block | E2 ends "last updated {age}" (or "not updated yet"); leads "{n} issues", "Showing the first {n} issues", "No issues match “{name}”", "No issues match these filters", "Your changes apply at the next update"; "Updating…" while a sync runs (§3.1) |
| Footnotes | "Includes overdue issues." (Next 7 days); "Newest updated first." (builder); "“Needs you” checks only the issues shown." (limit); "Copy a search or saved filter link from Jira, or a JQL query, then click Paste." (always visible); "Opens this search in Jira. JiraBar doesn't see changes you make there. To use them, copy the link and click Paste."; "Optional. JiraBar uses it to mark which issues are yours when your server doesn't say who is signed in." (Server username with a token); "This is the query JiraBar sends to Jira. You don't need to edit it: the filters write it for you. Leave it empty to use “My open issues”."; "The filters update when you finish editing." (while editing); Keychain note "Saved in your Keychain. Sent only to {site}." (P14) |
| Existing footnotes kept verbatim | "Generate an API Token in your Atlassian account settings." (link), "Generate a Personal Access Token in your Jira profile settings. Available on Jira Server 8.14+ and Data Center.", "Basic authentication using your Jira username and password. For older Jira Server instances." |
| Removed copy | "Use advanced search in Jira to create a JQL query and then paste it here." (asked the person to write a query, OD-Q1); "JQL Query:"; revision 6: "Jira search" and "Updates" (section headers), "Show up to … issues" (label), "Undo", "Changes you make there stay in Jira until you paste the link here." (suggested Jira keeps unsaved edits), "Optional. JiraBar uses it to find your issues …" (the username marks issues, the query finds them), "Removed: {conditions}" and "Removed your query: {its first 80 characters}…" (replaced by the full "Replaced …" line) |
| State copy | final in §3.1 to §3.5; `{time}` is a short local time with monospaced digits; `{code}` appears only for an HTTP status |

---

## 5. Keyboard and VoiceOver

**Keyboard.**

- Tab order follows the reading order: E3 links → site → sign-in fields → "Check connection" → "Start from" → "Assigned to" → "Status" → "Projects" → "Issue types" → "Priority" → "Due" → the three switches → exception-row buttons ("Remove saved filter", "Try again", "Start over") → "Put back query" when shown → "Paste" → "Edit in Jira" → "Advanced" → the JQL field (when expanded) → issue limit → "Check every". With macOS Keyboard navigation off, Tab moves between text fields only, as in every Mac app; with it on, every control is reached. VoiceOver reaches everything either way.
- Segmented "Assigned to": ← and → change the choice. Pop-ups: Space opens, arrows move, Return chooses, Esc closes without change. Switches: Space.
- Multi-select popover: Space or Return on the row button opens it with focus in the search field (or on the first row when there is no search field); typing filters; ↓ moves into the list; ↑ and ↓ move between rows; Space checks or unchecks the focused row; Esc or Return closes it and returns focus to the row button. No keyboard trap.
- "Advanced": Space or Return toggles it. In the JQL field, Return or Tab finishes editing (the filters update); Option-Return inserts a line break.
- "Put back query" is reachable by Tab while shown; it is not bound to ⌘Z, which stays with the text fields.
- The site and Jira URL fields save on Return or when Tab or a click moves focus away (§2.2 E4).
- Esc closes the window when no popover or menu is open (⌘W also). Return runs "Check connection" only while a sign-in field has focus.

**VoiceOver.**

- E1 is the window's heading (`accessibilityHeading(.h1)`); section headers are headers; "Advanced" is a disclosure triangle read with its state ("Advanced, collapsed").
- Every control has a visible label through `LabeledContent` or the form row; secure fields keep "API token", "Token" or "Password" labels (existing).
- "Start from": "Start from, My open issues, pop-up button". "Assigned to": the segmented control reads its label and the selected segment. Multi-select buttons: label "Projects", value the full selection ("Mobile App, Web Platform"), hint "Opens a list of projects to choose from." Popover rows: checkboxes "Mobile App, MOB, checked"; the search field is labelled "Search projects"; the "not found" mark reads "Mobile App, not found on acme.atlassian.net, checked". Switch hints: "Only issues you're watching.", "Only issues you reported.", "Only issues updated in the last 7 days."; the Due picker's hint is "Includes overdue issues." while "Next 7 days" is chosen.
- Exception rows: "Also in your query" reads each kept condition as its value; the statement row reads as one element with its reason, then the "Start over" button with the hint "Replaces your query with My open issues."; the saved-filter row reads "Saved filter, Team sprint". "Put back query" reads "Put back previous query, button" with the hint "Restores the query shown above."; the "Replaced …" line reads as one element whose value is the full replaced text.
- Announcements (`AccessibilityNotification.Announcement`, `A11Y-08`): a check result (the E1 sentence); the save check's outcome ("Jira accepts this query." or "Jira didn't accept this query: …"); list failures and empty lists when the popover is open; every receipt ("Filled the filters from your link.", "Now showing “Watching”.", "Put back your previous query.", "There's no text on the clipboard. …", "Jira asked JiraBar to slow down. …"). Changing a facet announces nothing beyond the control's own value change until the check returns.
- Inline errors sit directly under their field and are also set as the field's accessibility hint (`A11Y-12`).
- Colour independence: every state has its symbol and sentence.
- Reduce Motion: no animation beyond system control, popover and disclosure transitions, which follow the system setting.
- Verification is blocked until rendered (specification only).

---

## 6. Architecture

| Layer | Type | Responsibility |
| --- | --- | --- |
| Domain (`Core/`) | `ConnectionStatus` | pure judgment from `SyncState` + the last check result (including the save check) + `ConnectionGate` + `now` and the refresh interval (for `FreshnessPolicy`) → the first §3.1 state by precedence, E2's lead, and an ordered problem list with `SettingsField` targets |
| Domain | `SyncState.syncedQuery` | added to the shared sync state: the effective query text of the search that produced the current issues, in memory only (`nil` for a snapshot restored from the cache until the first sync); no Defaults key, nothing encoded in `jql` (OD-S1) |
| Domain | `SyncFailure` (shared with the issue window) | one class per cause: `.offline`; `.unreachable` (DNS, connection failure or timeout, retryable); `.serverError(code)` (5xx); `.rateLimited(retryAt:)` (429 with `Retry-After`, P28, A41); `.signInRejected`; `.accessRefused` (403); `.queryRejected(messages)`. §3.1, §3.3 and §3.4 copy all key off this class |
| Domain | `ConnectionGate` | `isChecked` for the current site, account and secret: false after any saved change to one of them, true after a successful "Check connection" or sync with the current values; in memory, no secret or digest stored. `FacetCatalog`, `QueryCheck`, the identity probe and the refresh timer (while Settings is open) ask it before any automatic request |
| Domain | `ReplacementHistory` | the stored texts from before each replacement in this window (a stack); `push`, `pop`, `top` for the "Replaced …" line; held as view state for the window's lifetime, never stored |
| Domain | `SettingsField` | site, jiraURL, email, username, credential, issues, advancedQuery, limit; shared with `Route.settings(focus:)`. `issues` focuses "Start from"; `advancedQuery` expands Advanced and focuses the field. |
| Domain | `ResultLimit` | parse and validate the `maxResults` string (whole number ≥ 1) |
| Domain | `IssueFilter` | the builder state: `savedFilterID: Int?`, `assignee` (`.me`, `.unassigned`, `.anyone`), `status` (`.unresolved`, `.toDo`, `.inProgress`, `.done`, `.any`), `projects`, `issueTypes`, `priorities` (ordered, unique values), `due` (`.any`, `.overdue`, `.next7Days`), `watching`, `reportedByMe`, `updatedInLast7Days`, `keptConditions: [String]`, `keptSort: String?`; `static let defaults`; `isUnrestricted` |
| Domain | `IssueFilterJQL` | `read(_ stored: String) -> IssueFilterReading` and `write(_ filter: IssueFilter) -> String?` (`""` for the defaults, `nil` when unrestricted); `text(_:)` for the Advanced field and "Edit in Jira". `IssueFilterReading` is `.filters(IssueFilter)`, `.partly(IssueFilter)` or `.asWritten(AsWrittenReason)` with reasons `.orOrNot`, `.noFilterMatches`, `.unreadable`. |
| Domain | `JQLClauses` | the tokenizer: splits the text into top-level `AND` conditions and an `ORDER BY`, outside quotes and brackets; recognises the spellings in the reader table below; quotes and escapes values (A31) |
| Domain | `QueryPreset` | `myOpenIssues`, `reportedByMe`, `watching`, `recentlyUpdated` → `IssueFilter` (§2.3); `matching(_:)` for "Start from" |
| Domain | `PastedSearch` | `read(_ text: String, site: JiraEndpoints) -> PastedSearch`: `.jql(String)`, `.savedFilter(Int)`, `.otherSite(host: String, isSavedFilter: Bool)`, `.noSearch`, `.noText` (empty or white space), `.notJiraText` (§2.5, A33). Text that is not a link is `.jql` only when `JQLClauses` reads it whole and finds at least one field, operator, value condition with an identifier field (§2.5); anything else is `.notJiraText` |
| Presentation | `SettingsSummary` | E1, E2, E3, exception rows, receipts and inline copy for every state in §3, by the §3.1 precedence; unit-tested like `PopoverSummary` |
| Presentation | `FacetListState<Item>` | `.notAvailable`, `.waitingForCheck`, `.loading`, `.loaded(items, hasMore:)`, `.searching`, `.failed(code)`, `.unreachable`, `.rateLimited(retryAt:)`, `.offline`, `.needsSignIn`, `.empty`; with the copy in §3.4 |
| App | `ConnectionChecker` | replaces `JiraTokenValidator`: closure-based `JiraClient.validateCredentials` (P11) then one search with `maxResults=1`; reports a `SyncFailure` or success; never a count (A13) |
| App | `QueryCheck` | the save check (§2.6, A36): debounced one second, cancels a pending check when the query changes again; waits while `ConnectionGate` is unchecked or a `Retry-After` time is pending |
| App | `FacetCatalog` | loads the four lists (§2.4) through new `JiraEndpoints` routes for the configured host (P14), only while `ConnectionGate.isChecked`; Cloud and Server paths kept explicit (`AGENTS.md`); waits out a `Retry-After` time |
| App | `SettingsView` + `StatusSection`, `SiteSection`, `SignInSection`, `IssuesSection` (with `JiraSearchRows`), `RefreshSection`, `MultiSelectPopover` | `Form { … }.formStyle(.grouped).safeAreaBar(edge: .top) { StatusSection() }.scrollEdgeEffectStyle(.hard, for: .top)` (macOS 26); `IssuesSection` is six consecutive `Section`s under one header (§2.2); existing `@Default` and `@FromKeychain` bindings; the site and Jira URL fields are `TextField`s that save on `.onSubmit` and on focus loss (no `DebounceTextField`, §2.6); the other text fields keep `DebounceTextField` |
| App | `AppDelegate.openSettingsWindow(focus:)` | today's `openPreferencesWindow` with the new title and a focus parameter |

No new Defaults or Keychain keys (OD-S1): the builder reads and writes the existing `jql` string; the Advanced disclosure state, the replacement history and the loaded lists are view state (`@State`), never stored; `SyncState.syncedQuery` and `ConnectionGate` live in memory. Existing key names unchanged.

### 6.1 The reader

Field names, keywords and functions compare case-insensitively (A29); white space is free outside quotes; values may be unquoted, double-quoted or single-quoted. Each facet takes the first condition that matches it; a second condition on the same field is kept as written.

| Facet | Spellings read |
| --- | --- |
| Saved filter | `filter = 10100`, `filter = "10100"` (positive whole numbers only; a filter name is kept as written) |
| Assigned to | Me: `assignee = currentUser()`, `assignee in (currentUser())`. Unassigned: `assignee is EMPTY` |
| Status | Unresolved: `resolution = Unresolved`. To do, In progress, Done: `statusCategory = "To Do"`, `"In Progress"`, `Done` (quoted or not) |
| Projects | `project` or `space` with `=` one value or `in (…)` |
| Issue types | `type`, `issuetype`, `workType` with `=` or `in (…)` |
| Priority | `priority` with `=` or `in (…)` |
| Due | Overdue: `duedate` or `due` `< startOfDay()`. Next 7 days: `duedate` or `due` `<= endOfDay("+7d")` or `endOfDay("+7")` |
| Watching | `watcher = currentUser()` |
| Reported by me | `reporter = currentUser()` |
| Updated in the last 7 days | `updated >= "-7d"`, `updated >= -7d`, `updated >= "-1w"`, `updated >= -1w` |
| Sort | `ORDER BY updated DESC`, or no `ORDER BY`, reads as the builder's sort; anything else is kept as written (OD-Q11) |

Anything else at the top level (another field, another operator or value, a bracketed group) is a kept condition, in its original text and order. A top-level `OR` or `NOT`, a text where no condition maps, or a text JiraBar cannot tokenize reads as written.

### 6.2 Unit-test matrix (hostless, `Core/`)

| ID | Input | Expected | Rule |
| --- | --- | --- | --- |
| RT-01 | `""` | `.filters(.defaults)`; `write(.defaults) == ""` | OD-Q7, OD-S1 |
| RT-02 | `"  \n "` | `.filters(.defaults)` | OD-Q7 |
| RT-03 | `DefaultQuery.myOpenIssues` | `.filters(.defaults)`; `text(.defaults) == DefaultQuery.myOpenIssues` byte for byte | OD-Q3 |
| RT-04 | `assignee=currentUser() and resolution = unresolved order by updated desc` | `.filters(.defaults)` | A29 |
| RT-05 | `assignee = currentUser() AND resolution = Unresolved` (no sort) | `.filters(.defaults)`; the next write stores `""` | OD-Q11 |
| RT-06 | each `QueryPreset` | `text(preset.filter)` equals the "Writes" column in §2.3 (`""` for My open issues); `read` of that text returns the preset's state; `matching` returns the preset | OD-Q3, OD-Q10 |
| RT-07 | Status To do, In progress, Done, Any status with the other defaults | `assignee = currentUser() AND statusCategory = "To Do" ORDER BY updated DESC`; `… statusCategory = "In Progress" …`; `… statusCategory = Done …`; `assignee = currentUser() ORDER BY updated DESC` | OD-Q2, P24, A39 |
| RT-08 | Assigned to Unassigned; Anyone (other defaults) | `assignee is EMPTY AND resolution = Unresolved ORDER BY updated DESC`; `resolution = Unresolved ORDER BY updated DESC` | OD-Q2, P27 |
| RT-09 | Due Overdue; Next 7 days (other defaults) | `assignee = currentUser() AND resolution = Unresolved AND duedate < startOfDay() ORDER BY updated DESC`; `… AND duedate <= endOfDay("+7d") ORDER BY updated DESC` | OD-Q8 |
| RT-10 | Projects `[ABC]`; `[ABC, MOB]`; Issue types `[Bug, Story]`; Priority `[High]` | `project = "ABC"`; `project in ("ABC", "MOB")`; `type in ("Bug", "Story")`; `priority = "High"`, each in its place in the order | OD-Q2, A31 |
| RT-11 | saved filter 10100 alone; with Assigned to Me | `filter = 10100 ORDER BY updated DESC`; `filter = 10100 AND assignee = currentUser() ORDER BY updated DESC` | OD-Q4 |
| RT-12 | every facet set | `filter = 10100 AND assignee = currentUser() AND resolution = Unresolved AND project in ("ABC", "MOB") AND type = "Bug" AND priority in ("Highest", "High") AND duedate <= endOfDay("+7d") AND watcher = currentUser() AND reporter = currentUser() AND updated >= "-7d" ORDER BY updated DESC` | clause order |
| RT-13 | property: every state over Assigned to (3) × Status (5) × Due (3) × the three switches (8) × Projects, Issue types and Priority each none, one or two values (27) × saved filter none or one (2): 19,440 states | `read(text(s)) == .filters(s)` and every text is distinct, except the one unrestricted state, for which `write` returns `nil` | OD-S1 round trip |
| RT-14 | `space = ABC`, `issuetype = Bug`, `workType in (Bug)`, `due < startOfDay()`, `dueDate <= endOfDay("+7")`, `updated >= -7d`, `updated >= "-1w"`, `assignee in (currentUser())`, `statusCategory = 'To Do'`, `filter = "10100"`, values unquoted and single-quoted | each maps to the same facet value as its canonical spelling | P27, A29, A30 |
| RT-15 | an issue type named `Bug "legacy"` | writes `type = "Bug \"legacy\""`; reads back to the same name | A31 |
| RT-16 | `assignee = currentUser() AND sprint in openSprints() ORDER BY updated DESC`, then Watching turned on | `.partly` with Me, Any status, kept `["sprint in openSprints()"]`; the write is `assignee = currentUser() AND watcher = currentUser() AND sprint in openSprints() ORDER BY updated DESC` | OD-Q6 |
| RT-17 | `project = ABC ORDER BY duedate ASC` | `.partly` with Anyone, Any status, Projects `[ABC]`, kept sort `duedate ASC`; writes `project = "ABC" ORDER BY duedate ASC` | OD-Q11 |
| RT-18 | `statusCategory != Done`, `statusCategory in ("To Do", "In Progress")`, `resolution is EMPTY`, `assignee was currentUser()`, `project != ABC`, `updated >= -14d`, `duedate <= endOfDay("+3d")`, `filter = "Team sprint"`, each beside `assignee = currentUser()` | `.partly`; each kept exactly as written | OD-Q6 |
| RT-19 | `assignee = currentUser() AND assignee is EMPTY AND resolution = Unresolved` | `.partly`: assignee Me; `assignee is EMPTY` kept | OD-Q6 |
| RT-20 | `(project = ABC OR project = MOB) AND assignee = currentUser()` | `.partly`: Me; `(project = ABC OR project = MOB)` kept | OD-Q6 |
| RT-21 | `summary ~ "this AND that" AND assignee = currentUser()` | `.partly`: Me; `summary ~ "this AND that"` kept (no split inside quotes) | tokenizer |
| RT-22 | `assignee = currentUser() OR reporter = currentUser()`; `NOT project = ABC`; `sprint in openSprints() ORDER BY rank`; `summary ~ "oops` | `.asWritten(.orOrNot)`; `.asWritten(.orOrNot)`; `.asWritten(.noFilterMatches)`; `.asWritten(.unreadable)` | OD-Q6 |
| RT-23 | `ORDER BY updated DESC`; the all-any state | `.filters` with `isUnrestricted == true`; `write` returns `nil` | OD-Q12, P26 |
| RT-24 | kept conditions with unusual spacing and case | written back byte for byte, in their original order, after any facet change | OD-Q6 |
| RT-25 | the defaults reached through a preset, "Start over", or facet changes | `write` returns `""` each time | OD-S1 |
| RT-26 | stored `assignee = currentUser() OR reporter = currentUser() ORDER BY updated DESC` (as written); "Start from" Watching; then Watching off and Projects `[ABC]`; then "Put back query" | the receipt after "Start from" names the full replaced text; `ReplacementHistory.top` is still that text after the facet changes; put back stores it byte for byte and reads `.asWritten(.orOrNot)`; the history is then empty | OD-Q6, `ACT-19` |
| RT-27 | the defaults; "Start from" Recently updated; then "Start from" a saved filter; then "Put back query" twice | first put back restores the Recently updated text and the receipt names "Recently updated"; second restores `""`; the button is gone after the second | `ACT-19` |
| RT-28 | text committed under Advanced: `ORDER BY created DESC`; `   ` (white space) | first: not stored, the stored query unchanged, the reading is "needs a filter"; second: stores `""` (the defaults) | OD-Q12, OD-Q7 |
| PL-01 | `https://acme.atlassian.net/issues/?jql=project%20%3D%20ABC` (site `acme`) | `.jql("project = ABC")` | A33 |
| PL-02 | `https://acme.atlassian.net/issues/?filter=10100` | `.savedFilter(10100)` | P25, A33 |
| PL-03 | `https://acme.atlassian.net/issues/?filter=10100&jql=project%20%3D%20ABC` | `.jql("project = ABC")` | A33 |
| PL-04 | `https://acme.atlassian.net/browse/ABC-1?jql=assignee%20%3D%20currentUser()` | `.jql("assignee = currentUser()")` | A33 |
| PL-05 | `https://jira.example.com/secure/IssueNavigator.jspa?jqlQuery=project%3DABC` (Server site `https://jira.example.com`) | `.jql("project=ABC")` | A33 |
| PL-06 | `https://other.atlassian.net/issues/?jql=…`; `https://other.atlassian.net/issues/?filter=10100` | `.otherSite(host: "other.atlassian.net", isSavedFilter: false)`; `…isSavedFilter: true` | P14 |
| PL-07 | `https://acme.atlassian.net/browse/ABC-1`; `…/issues/?filter=-1`; `…/issues/?filter=abc` | `.noSearch` | A33 |
| PL-08 | `assignee = currentUser() AND project = ABC` (not a link) | `.jql(…)` | OD-Q5 |
| PL-09 | `hello world` | `.notJiraText` | §2.5 |
| PL-10 | `HTTP://ACME.atlassian.net/issues/?jql=…`; text with surrounding white space | same as the lower-case, trimmed form (host compared case-insensitively, scheme ignored) | A33 |
| PL-11 | Server site `https://jira.example.com/jira`: a link under `/jira/…`; a link under `/other/…` | `.jql(…)`; `.otherSite(…)` | P14 |
| PL-12 | `the build is in review`; `I was in the standup, is it done?`; `changed my mind` | `.notJiraText` each (prose containing `is`, `in`, `was`, `changed`) | §2.5 |
| PL-13 | `= ABC`; `in progress`; `project =` | `.notJiraText` each (no identifier field, or no value) | §2.5 |
| PL-14 | `status was Done`; `cf[10010] = 5`; `"Story Points" > 3` | `.jql(…)` each (a field, operator, value condition) | §2.5 |
| PL-15 | `""`; `"  \n\t "` | `.noText` | §3.5 |
| PL-16 | `see project = ABC for details` | `.notJiraText` (the text does not read whole as JQL) | §2.5 |

Shared failure classes (`SyncFailure`, hostless):

| ID | Input | Expected | Rule |
| --- | --- | --- | --- |
| SF-01 | `URLError.timedOut`; `.cannotFindHost`; `.cannotConnectToHost` | `.unreachable` each, retryable; §3.1 "Can't reach {site}", §3.3 "can't reach" receipt and §3.4 "Can't reach the site" copy, none with a `({code})` | `CONT-03` |
| SF-02 | HTTP 429 with `Retry-After: 30`; with no header; with `Retry-After: soon` | `.rateLimited(retryAt: now + 30 s)`; `now + 60 s` twice (A41) | P28 |
| SF-03 | HTTP 503 | `.serverError(503)`; copy carries "(503)" | `CONT-03` |

Status block (`SettingsSummary`, hostless, fixtures with a fixed `now`):

| ID | Input | Expected | Rule |
| --- | --- | --- | --- |
| SS-01 | connected, 12 issues synced for the default query; the stored query then changes to Watching (save check accepted) | E1 "Connected to {site}"; E2 "Your changes apply at the next update · last updated {age}"; no count, no "Watching" | `HON-01` |
| SS-02 | SS-01, then a sync with the stored query returns 0 issues | E2 "No issues match “Watching” · last updated {age}" | `HON-01` |
| SS-03 | snapshot restored from the cache, `syncedQuery == nil` | E2 "Last updated {age}" with no lead | `HON-01` |
| SS-04 | 0 issues synced for a Custom query, then "Start from" set to a preset without a sync | E2 "Your changes apply at the next update · …", never the preset's name | `HON-01` |
| SS-05 | pairs: query rejected + offline within budget; capped + account not confirmed; an old sign-in rejected then a saved token change; rate limited + stale; not set up + offline | E1 by precedence: query rejected; account not confirmed (capped line under the limit kept); not checked yet; rate limited; not set up | `STATE-01` |
| SS-06 | every §3.1 state | E2 ends "last updated {age}" (or "not updated yet") in every state except Not set up | R1, `STATE-01` |

App behaviour (stub client, no network):

| ID | Input | Expected | Rule |
| --- | --- | --- | --- |
| AT-01 | Settings open with a checked Server site; the Jira URL field is edited to `https://jira.co`, then focus leaves it | the URL is saved; no request of any kind goes to any host (no list, filter name, save check, identity probe or timer refresh) until "Check connection" is pressed; that press sends one check to `https://jira.co` | X3, P14 |
| AT-02 | a new API token pasted on Cloud | no list load or save check until a successful "Check connection"; then the lists load once | X3 |
| AT-03 | typing in the site field without Return or focus change | nothing is saved and nothing is sent | X3 |

---

## 7. Build placement

Phase 4 of the plan in `.considered/menu-bar-popover/DESIGN.md` §7. Until then the slice links to the existing Preferences window. The `Core/` reader, writer, presets and paste reader (§6) can land first with their tests (§6.2), since nothing calls them until the view does. A fixtures preview of every §3 state is part of phase 1 so both surfaces share `SyncFailure` copy. Phase 1 also checks, on the first render: the squint test with E1 at `.title2` against the section headers; that rows scrolled under the `safeAreaBar` are not legible through the hard edge effect (otherwise the §2.2 fallback background); the Paste button with an empty clipboard, an image only, and white space only (A40); and the save check on a Cloud fixture for each Status choice (A39).

## 8. Supersession ledger (owner's design versus this proposal)

| ID | Owner's current version | Proposal version | Recommendation |
| --- | --- | --- | --- |
| T-1 | Window title "Preferences"; menu item "Preferences..." | "JiraBar Settings"; "Settings…" | proposal (macOS naming) |
| T-2 | Centered `Form` with spacers | Grouped `Form` with five sections under a status block | proposal |
| T-3 | "Test" button with an icon-only valid or invalid result | "Check connection" with a text result and time, and the status block | proposal |
| T-4 | Labels with colons: "Org Name:", "API Token:", "Auth Type:", "JQL Query:", "Max Results:", "Refresh Rate:" | "Site", "API token", "Sign in with", the Issues facets, "Issue limit", "Check every" | proposal |
| T-5 | JQL hint: "Use advanced search in Jira to create a JQL query and then paste it here." | Removed: it asks the person to write a query. "Paste" and "Edit in Jira" carry the same round trip without writing one | owner decision (OD-Q1, OD-Q5) |
| T-6 | Segmented "Jira Cloud" / "Self-Hosted / Server" | kept | unchanged |
| T-7 | Refresh options 1, 5, 10, 15, 30 minutes | kept | unchanged |
| T-8 | Debounced site fields (0.5 s); Keychain-backed secure fields | The site and Jira URL fields save on Return or when focus leaves them, and nothing automatic is sent to a changed site or credential until "Check connection" succeeds; secure fields kept | proposal (a half-typed host never receives the credential, X3) |
| T-9 | Username field shown only for "Username & Password" | Also shown, as optional, for a Personal Access Token (same `jiraServerUsername` key), so "Needs you" works on a server that does not report the signed-in user | proposal (remedy for the account-not-confirmed state) |
| T-10 | One free-text "JQL Query:" field; since OD-Q7 its placeholder shows the default query | "Start from" (presets and starred saved filters), nine facets, Paste and "Edit in Jira"; the JQL field stays only under a collapsed "Advanced" disclosure | owner decision (OD-Q1 to OD-Q6, OD-S1) |
| T-11 | All nine facets visible in the default view (OD-Q2, OD-Q9) | Declined alternative (review of revision 5, F14): keep Start from, Assigned to, Status and Projects visible; put Issue types, Priority, Due and the three switches under a "More filters" disclosure showing an active count ("More filters · 2 on"), opened expanded when any is set | owner's version (OD-Q9); density handled by grouping and spacing (§2.2) |

## 9. Outcomes served

| Outcome | Statement | Measure | Signal | Acceptance check | Confidence |
| --- | --- | --- | --- | --- | --- |
| O3 | Minimize the likelihood of acting on out-of-date issue data without knowing its age | settings closes with a connected state | log `settings.check` result | When a token is rejected, the developer can paste a new one and see "Connected" before closing the window. (hypothesis) | hypothesis |
| OD-Q1 (owner decision, not an outcome) | Choosing which issues JiraBar shows never requires typing JQL | every preset, saved filter and facet is reachable with the pointer or the keyboard without the Advanced field | log `settings.query.source` (preset, savedFilter, facet, paste, advanced) | When the list shows the wrong issues, the developer can choose "Watching" or a starred filter and see "Jira accepts this query." without opening Advanced. | owner decision |

## 10. Limitations

- Specification only; visual and accessibility gates are blocked until rendered.
- No count is shown for a query, by owner decision; "Check connection" and the save check report acceptance only (A13, A36).
- The filters' date boundaries are Jira's, not the Mac's local day (A25); "Unresolved" trusts the workflow's resolution (A26).
- Several JQL spellings rest on assumptions checked only by Jira's response: case-insensitive field names for `duedate` (A29), `project` on Cloud (A30), backslash escapes (A31), and the status category names "To Do" and "In Progress" on Cloud (A39; the Cloud JQL reference documents only `statusCategory = Done`). Jira's check names any clause it rejects.
- Link forms other than `/issues/?filter=` and the existing `/issues?jql=` route are assumed (A33).
- The capped-set guidance proposed in `menu-bar-popover` §8 Q9 stays open there; this surface states only "More issues match than JiraBar shows. Raise the limit to see more."
- macOS facts checked on developer.apple.com, 2026-12-22: HIG Typography, macOS built-in text styles (Title 2 Regular 17 pt, Headline Bold 13 pt, Body Regular 13 pt, Callout Regular 12 pt, Footnote Regular 10 pt; "macOS doesn't support Dynamic Type"); SwiftUI `safeAreaBar(edge:alignment:spacing:content:)` and `scrollEdgeEffectStyle(_:for:)` with `ScrollEdgeEffectStyle.hard` (macOS 26); `safeAreaInset(edge:…)` (macOS 12, the fallback); `PasteButton` ("validates and invalidates based on changes to the pasteboard on iOS, but not on macOS"; `init(payloadType:onPaste:)`, macOS 13, handler called "with at least one item"); `NSPasteboard.AccessBehavior` (macOS 15.4; user-originated paste access is always allowed without a notification); `GroupedFormStyle` (leading labels, trailing controls). Whether the hard edge effect hides scrolled rows fully, and what the Paste handler does with an empty clipboard (A40), need the first render.
- A 429 is documented for Cloud and for Data Center with rate limiting on (P28); the unit of `Retry-After` and the 60 s fallback are assumed (A41).
- The close refresh (P2) is the first request to a changed site when the person closes Settings without checking; nothing else is sent to it before a check.
- The review packet (`REVIEW-PACKET.md`) is re-frozen for revision 6; the fresh critique has not run.

## 11. Open questions for the owner

- [x] Should "Reported by me" and "Watching" show unresolved issues from anyone (A32)? Resolved: yes (OD-Q10).
- [x] Should the builder offer a sort choice (A37)? Resolved: no sort control; always `updated DESC`, other sorts kept as written (OD-Q11).
- [x] Should a Server query with no restriction also be refused (A28)? Resolved: yes, the same rule as Cloud (OD-Q12).
- [ ] After a query change, should JiraBar refresh as soon as Jira accepts the new query, so the status block can show its count right away? Recommended: no. The status block says "Your changes apply at the next update"; an immediate refresh would show a count for each change, close to the live match count the owner declined.
- [ ] Should closing Settings after a site change that was never checked still run the close refresh (P2), which is then the first credentialed request to that site? Recommended: yes, keep it: the site was saved on Return or focus leaving, so it is the person's chosen site, and the refresh's result appears in the issue window at once.

## 12. Revision record

### Revision 6, 2026-12-22

Sources: the review of revision 5 (`REVIEW.r1.json`, a byte copy of `REVIEW.json` taken before this revision; `REVIEW.json` is now marked stale; REVISE 101/140; finding ids F1 to F18) and owner decisions OD-Q9 to OD-Q12 (`elicited (owner)`, 2026-12-22, `FRAME.md`). Ids are stable: no `Q#`, `E#`, `A#`, `OD-*`, `T-#`, `RT-#` or `PL-#` was renumbered; new ids continue each series (A39 to A41, RT-26 to RT-28, PL-12 to PL-16, T-11) or start one (SF-, SS-, AT-). The contract changed in one action label (`"Undo"` to `"Put back query"`) and its deleted list. This record lists what changed; it is not evidence that any change works.

| Id | Severity | Change | Sections |
| --- | --- | --- | --- |
| F1 | S1 | The shared sync state records the query text each sync ran (`SyncState.syncedQuery`, in memory); E2 shows a count, "No issues match" or "Showing the first …" only while the stored query is that query, names it from the synced query and never from the current "Start from", and otherwise reads "Your changes apply at the next update · last updated {age}"; SS-01 to SS-04. The refresh-after-check route was not taken; it is §11's first open question | §1, §2.2 E2, §2.6, §3.1, §4, §6, §6.2; STRUCTURE E2 |
| F2 | S2 | Site and Jira URL fields save on Return or focus loss, no debounce; `ConnectionGate`: no automatic request (lists, saved-filter name, save check, identity probe, timer refresh while Settings is open) to a changed site or credential until "Check connection" or a sync succeeds with it; new list state "Waiting for a check", receipt "connection not checked", connection state "Not checked yet" redefined; AT-01 to AT-03; ledger T-8 | §2.2 E4, E5, §2.4, §2.6, §3.1, §3.3, §3.4, §5, §6, §6.2, §8, §10; STRUCTURE layout plan; FRAME flow facts |
| F3 | S2 | Every replacement receipt names what it replaced, by name or in full text, never cut; `ReplacementHistory` keeps each replaced text for the window's lifetime; "Put back query" survives later facet changes and walks back one replacement per press; "Removed: …" and the 80-character "Start over" receipt are gone; RT-26, RT-27 | §2.2 sketch, E7.6, §2.6, §3.3, §3.5, §3.6, §4, §5, §6, §6.2; STRUCTURE A2, A3, A7, A9; CONTRACT ACTIONS |
| F4 | S3 | E1 `.title2` (17 pt), E2 and E3 `.callout` (12 pt) with monospaced digits; E1 points recomputed (position 2 + size 2 + whitespace 1 = 5); squint test on the first render | §2.2, §7; STRUCTURE E1, E2, HIER-04 |
| F5 | S3 | The status block is the form's `safeAreaBar(edge: .top)` with the hard scroll edge effect (macOS 26), not a `Section`; fallback background and divider if the first render shows rows through it | §2.1, §2.2 E1, §6, §7; STRUCTURE layout plan |
| F6 | S3 | Dimming claim removed (macOS does not validate `PasteButton`); the footnote is always visible; "No text on the clipboard" receipt for white-space text; A40 for the empty-clipboard click; PL-15 | §2.2 E10.1, §2.5, §3.5, §6; STRUCTURE A3, ACT-17; FRAME A40 |
| F7 | S3 | A saved filter that cannot load is classified by cause; the "may have been deleted" copy only for a Cloud 400 (and a Server 404 if fixtures show one) | §3.2 |
| F8 | S3 | Server username footnote: "uses it to mark which issues are yours" | §2.2 E5, §4 |
| F9 | S3 | A39: Cloud accepts "To Do" and "In Progress" in `statusCategory` (not documented for Cloud JQL); cited beside P24; phase 1 Cloud check; limitation | §2.3, §6.2 RT-07, §7, §10; FRAME A39 |
| F10 | S3 | Text becomes JQL only when it reads whole as JQL with at least one field, operator, value condition on an identifier field; PL-12 to PL-14, PL-16 | §2.5, §6, §6.2 |
| F11 | S3 | A timeout is always `SyncFailure.unreachable` (retryable) in §3.1, §3.3 and §3.4; `({code})` only for HTTP statuses; new list state "Can't reach the site"; SF-01, SF-03 | §3.1, §3.3, §3.4, §4, §6, §6.2 |
| F12 | S3 | Section "Updates" renamed "Refresh"; the fetch time reads "last updated {age}" everywhere in E2; the owner's facet and preset names unchanged | §1, §2.2, §3.1, §4; STRUCTURE zone note; CONTRACT DELETED |
| F13 | S3 | §3.1 gains a precedence column mirroring the issue window's, and rows Refreshing, Stale and Rate limited (429, `Retry-After`, PRODUCT P28, A41); "last updated {age}" stays on E2 in every state but Not set up; site invalid gains its E3 link; lists and the save check wait while rate limited; SS-05, SS-06, SF-02 | §1, §3.1, §3.2, §3.3, §3.4, §6, §6.2; PRODUCT P28; FRAME A41 |
| F14 | S3 | Not applied: the owner declined the "More filters" disclosure (OD-Q9). All nine facets stay visible; the Issues section is grouped into system section groups of 3, 3 and 4 facet rows by spacing only; the declined alternative is ledger T-11 | §2.2 grouping, §8 T-11; STRUCTURE IA-22, deleted list; FRAME OD-Q9 |
| F15 | S3 | The "Jira search" rows (paste, "Edit in Jira", "Advanced") are the Issues section's group after the receipt and before the limit; every receipt, paste receipts included, shows in E7.6; cross-references read "under Advanced, below"; tab order follows | §2.2, §2.5, §3.2, §3.5, §4, §5, §6; STRUCTURE E10, zone note, IA-02 |
| F16 | S4 | "Issue limit" with a trailing field and "issues"; "Check every" with a trailing pop-up | §2.2, §4; STRUCTURE E8, E9, COMP-17 |
| F17 | S4 | "Edit in Jira" footnote: "JiraBar doesn't see changes you make there. To use them, copy the link and click Paste." | §2.2, §4 |
| F18 | S4 | "Undo" becomes "Put back query" (three words, `ACT-05`), accessibility label "Put back previous query", hint "Restores the query shown above." | §3.3, §4, §5; STRUCTURE A7; CONTRACT ACTIONS |
| OD-Q9 | owner | All nine facets stay visible; F14 declined | as F14 |
| OD-Q10 | owner | "Reported by me" and "Watching" show unresolved issues assigned to anyone; A32 resolved; values unchanged | §2.3, §6.2 RT-06, §11; FRAME A32 |
| OD-Q11 | owner | No sort control; always `updated DESC`; other sorts kept as written; A37 resolved | §2.3, §6.1, §6.2, §11; FRAME A37 |
| OD-Q12 | owner | An unrestricted query is refused on Server and Data Center too; a query typed under Advanced with no condition is not saved, and the Advanced field saves when editing finishes instead of as typed; A28 resolved; RT-28 | §2.3, §2.5, §2.6, §3.2, §6.2, §11; FRAME A28 |

**Fix during build** (needs a render or a live site to answer):

1. **Scroll edge (F5).** If scrolled rows stay legible under the status block, apply the §2.2 fallback (`.background(.windowBackground)` and a bottom `Divider()`), then re-run the squint test (F4).
2. **Paste with an empty clipboard (F6, A40).** If the handler is called with an empty array, show the "No text on the clipboard" receipt for that case too; if a click with no text gives no visible response at all and people miss the footnote, bring the options to the owner before adding any custom paste control, because a custom button that reads the clipboard would raise the macOS pasteboard alert.
3. **Status category on Cloud (F9, A39).** If Cloud rejects either name, write the names `GET /rest/api/3/statuscategory` returns (P24) instead of fixed strings.
4. **Rate limiting (F13, A41).** Capture a real 429 on Cloud (and Data Center with rate limiting on) and confirm the `Retry-After` unit.
