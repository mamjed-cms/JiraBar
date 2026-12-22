# Design: settings window

**Surface id:** `settings`
**Status:** draft (specification only)
**Review status:** review packet frozen 2026-12-22 (`REVIEW-PACKET.md`, revision 5); fresh critique pending
**Updated:** 2026-12-22, revision 5: choosing issues is always visual (owner decisions OD-Q1 to OD-Q8 and OD-S1, `FRAME.md`). A "Start from" menu (four presets and the starred saved filters), nine facets, paste of a Jira link or JQL, "Edit in Jira", and editable JQL only under a collapsed "Advanced" disclosure. The JQL and facets round-trip through pure `Core/` logic with no new storage. Revision 4's Filters | JQL switch, fixed "Assigned to: You" row, Sort by filter, match counts and replace alert are removed.
**Supersedes:** `JiraBar/Views/PreferencesView.swift` hosted by `AppDelegate.openPreferencesWindow`; revision 4 of this file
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
| Freshness promise | The status block reads the same sync state as the issue window: "Updated {age}" is the last successful fetch. A check result carries its own time ("Connected · 12:04"). Before any check it says "Not checked yet", never "Connected". A saved query reads "Saved" until Jira has checked it, never "Accepted" before that. |
| Platform scope | macOS 26.0+. One window, single pane. Deferred: launch at login, credential removal control, multiple accounts. |
| State inventory | Connection: not set up, not checked yet, checking, connected, sign-in rejected, access refused (Server), site unreachable, site invalid, offline, account not confirmed, Jira server error, Keychain write failed, limit invalid, capped, no issues match, query rejected. Query: default, a preset, a saved filter, filters, partly filters, as written, needs a filter, opening an existing query. Save check: saving and checking, accepted, rejected, not checked (offline, not connected, sign-in, server error). Lists: not available yet, loading, loaded, long, searching, no match, failed, offline, needs sign-in, empty, a choice Jira no longer has. Saved filters: loading, failed, offline, needs sign-in, none starred, a filter in use that is not starred, a filter that is gone. Paste: filled, filled partly, used as written, a saved filter link, another site's link, a link with no search, not a Jira link or query. Matrices in §3. |

---

## 2. Layout specification

### 2.1 Window

| Piece | Specification |
| --- | --- |
| Host | `NSWindow` with `styleMask [.titled, .closable]` (minimize and zoom dimmed, per Apple's settings guidance), not resizable, title "JiraBar Settings" (Apple: a settings window without multiple panes is titled "App Name Settings"), `isReleasedWhenClosed = false`, `frameAutosaveName` so its position is remembered. Content: `NSHostingController(rootView: SettingsView(…))` with `sizingOptions = [.preferredContentSize]`. Width 500 pt; height to content, at most the screen's visible height, after which the form scrolls under the fixed status block. |
| Reuse | Existing behaviour (P13): a second open brings the same window forward; `NSApp.activate()` then `makeKeyAndOrderFront`. Closing reschedules the timer and refreshes (P2). |
| Entry points | ⌘, and the gear in the issue window; "Settings…" in the status item's secondary-click menu; the issue window's "Open Settings" buttons (one label for every remedy), each passing a `SettingsField` to focus, and ⌘, while a problem is shown, which focuses the same field. |
| Help | "JiraBar Help" (brief R6) is reached from the issue window's More menu and the status item's secondary-click menu, and opens `https://github.com/mamjed-cms/JiraBar#readme` (owner decision OD10, `menu-bar-popover` `FRAME.md`). This window adds no Help control. |
| Material | macOS 26 system chrome: the title bar, menus and popovers take the system's Liquid Glass material; the grouped `Form` sits on the window background in system section groups. No custom glass, blur or tint anywhere (`COMP-19`). |

### 2.2 Zones and order

```
┌────────────────────── JiraBar Settings ──────────────── 500 pt ─┐
│ E1  ✓ Connected to acme.atlassian.net                            │ P0 (.headline + symbol)
│ E2    12 issues · updated 2 min ago                              │ P2 (.footnote, secondary)
│ E3    (problems only) Update API token ›   Edit query ›          │ P2 (links, blocking order)
├──────────────────────────────────────────────────────────────────┤
│ Jira site                                                        │ section header (P4)
│  [ Jira Cloud | Self-Hosted / Server ]                           │ E4 P1
│  Site          https:// [acme              ] .atlassian.net      │
├──────────────────────────────────────────────────────────────────┤
│ Sign-in                                                          │
│  Email         [ you@example.com                       ]         │ E5 P1
│  API token     [ ••••••••••••••                        ]         │
│  Saved in your Keychain. Sent only to acme.atlassian.net.        │
│  Generate an API Token in your Atlassian account settings.       │ E6 P3 (link = "Get API token")
│  Connected · 12:04                        [ Check connection ]   │ A1
├──────────────────────────────────────────────────────────────────┤
│ Issues                                                           │
│  Start from                  [ My open issues             ⌃⌄ ]   │ E7.1 A2 (pop-up)
│  Assigned to                 [ Me | Unassigned | Anyone ]        │ E7.2 (segmented)
│  Status                      [ Unresolved                 ⌃⌄ ]   │ E7.2 (pop-up)
│  Projects                    [ Any project                ⌃⌄ ]   │ E7.3 (opens a popover)
│  Issue types                 [ Any type                   ⌃⌄ ]   │ E7.3
│  Priority                    [ Any priority               ⌃⌄ ]   │ E7.3
│  Due                         [ Any                        ⌃⌄ ]   │ E7.4 (pop-up)
│  Watching                                             [ ◯  ]     │ E7.4 (switch)
│  Reported by me                                       [ ◯  ]     │ E7.4
│  Updated in the last 7 days                           [ ◯  ]     │ E7.4
│  Newest updated first.                                           │ footnote (P4)
│  ✓ Jira accepts this query.                                      │ E7.6 (after a change only)
│  Show up to [ 10 ] issues                                        │ E8 P2
│  “Needs you” checks only the issues shown.                       │
├──────────────────────────────────────────────────────────────────┤
│ Jira search                                                      │
│  From a Jira link or query                         [ Paste ]     │ E10.1 A3 (system PasteButton)
│  Copy a search or saved filter link from Jira, or a JQL          │
│  query, then click Paste.                                        │
│  Edit in Jira ↗                                                  │ E10.2 A5
│  Opens this search in Jira. Changes you make there stay in       │
│  Jira until you paste the link here.                             │
│  ▸ Advanced                                                      │ E10.3 (collapsed)
├──────────────────────────────────────────────────────────────────┤
│ Updates                                                          │
│  Check every [ 5 minutes ⌃⌄ ]                                    │ E9 P2
└──────────────────────────────────────────────────────────────────┘
```

Exception rows (E7.5) take their place between "Updated in the last 7 days" and the footnote, one row per exception, only while it applies:

```
│  Saved filter        Team sprint            Remove saved filter  │ E7.5 saved filter in use (A6)
│  Also in your query  sprint in openSprints()                     │ E7.5 partly filters
│                      Sorted by: duedate ASC                      │
│  The filters can't show these. JiraBar keeps them and sends      │
│  them to Jira. Change them under Advanced.                       │
```

When the query cannot be shown as filters, the facet rows E7.2 to E7.4 are replaced by one statement row, and "Advanced" opens expanded:

```
│ Issues                                                           │
│  Start from                  [ Custom                     ⌃⌄ ]   │
│  ⓘ Your query can't be shown as filters.            Start over   │ E7.5 as written (A9)
│    It uses OR or NOT between conditions. It runs exactly         │
│    as written; edit it under Advanced.                           │
│    Start over replaces it with “My open issues”.                 │
│  Show up to [ 10 ] issues                                        │
├──────────────────────────────────────────────────────────────────┤
│ Jira search                                                      │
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
| E1 status block | First `Section` with no header, outside the scrolling body. Symbol + one sentence, `.headline`. Symbols: connected `checkmark.circle`; not set up or not checked `circle.dashed`; checking small progress; problems use the same rail symbols as the issue window. |
| E2 | `.footnote` `.secondary` `.monospacedDigit()`; the last successful update from the shared sync state. |
| E3 | One link per problem, ordered site → sign-in → query; each sets focus to its field via `@FocusState`. Absent when nothing is wrong. "Edit query" focuses "Start from", or the Advanced field when the query is shown as written. |
| E4 | Segmented picker with the existing labels; Cloud site uses the existing "https:// [org] .atlassian.net" pattern; Server shows "Jira URL". |
| E5 | Cloud: Email, API token (`SecureField`). Server: "Sign in with" picker (Personal Access Token, Username & Password), Username (required for basic; for a token, shown as optional with the footnote "Optional. JiraBar uses it to find your issues when your server doesn't say who is signed in."), Token or Password. The optional username reuses the existing `jiraServerUsername` key, which token sign-in does not send (P20). Keychain note `.footnote`. Result line + A1 "Check connection" (`.borderedProminent`, default action when focus is in a sign-in field). |
| E6 | Existing help copy and link (Cloud) or existing Server footnotes. |
| E7.1 Start from | `Picker` in its macOS pop-up style. Items: "My open issues", "Reported by me", "Watching", "Recently updated"; a separator; a "Saved filters" section header and the starred filters by name (§2.4); and "Custom", disabled, present only while it is the selection. The selection is the preset or saved filter the builder equals (§2.3); otherwise "Custom". Choosing an item replaces the whole builder state (A2). |
| E7.2 | "Assigned to": segmented `Picker` with "Me", "Unassigned", "Anyone". "Status": pop-up with "Unresolved", a separator, "To do", "In progress", "Done", a separator, "Any status". |
| E7.3 | "Projects", "Issue types", "Priority": a bordered button the same height and width as the pop-ups beside it, showing the selection summary and a `chevron.up.chevron.down` symbol, which opens the multi-select popover (§2.4). Summary: "Any project" / "Any type" / "Any priority" when nothing is chosen; one name; two names joined by ", "; or "{first} and {n} more". The full list is the button's tooltip and accessibility value. |
| E7.4 | "Due": pop-up with "Any", a separator, "Overdue", "Next 7 days"; while "Next 7 days" is chosen, the footnote "Includes overdue issues." sits under it (OD-Q8). "Watching", "Reported by me", "Updated in the last 7 days": `Toggle` in switch style. |
| E7.5 | Exception rows (§3.2), `.footnote` weight except their labels; monospaced text for JQL conditions, selectable and wrapping, never truncated. |
| E7.6 | The query receipt: one `.footnote` line with a small symbol, under the builder's footnote, present only after a change in this window (§3.3). |
| E8 | Integer field, 60 pt wide, between "Show up to" and "issues"; footnote states the consequence (`CONT-06`). Stored to the existing `maxResults` string key; invalid input is not saved. |
| E9 | Picker "Check every" with the existing values 1, 5, 10, 15, 30 minutes. |
| E10.1 | Row label "From a Jira link or query", trailing SwiftUI `PasteButton(payloadType: String.self)`, which reads the clipboard only when clicked. Footnote: "Copy a search or saved filter link from Jira, or a JQL query, then click Paste." The paste receipt (§3.5) replaces the footnote until the next change. |
| E10.2 | "Edit in Jira" link button with the `arrow.up.forward.app` symbol; opens `searchResultsURL(jql: DefaultQuery.effective(jql))` (the existing P8 route) in the default browser. Footnote: "Opens this search in Jira. Changes you make there stay in Jira until you paste the link here." |
| E10.3 | `DisclosureGroup("Advanced")`, collapsed each time Settings opens, expanded at open only when the query is shown as written. Inside: label "JQL", `TextField(axis: .vertical)`, `lineLimit(3...6)`, `.body.monospaced()`, autocorrection, spelling, smart quotes, smart dashes and text replacement off; its value is the query JiraBar sends, `DefaultQuery.effective(jql)` (the default query when `jql` is empty); footnote "This is the query JiraBar sends to Jira. You don't need to edit it: the filters write it for you. Leave it empty to use “My open issues”." While the field has focus, a second footnote line: "The filters update when you finish editing." |

Spacing uses the grouped form's system metrics; no custom paddings beyond the 4 / 8 / 12 / 16 pt tokens shared with the issue window. Row labels are leading-aligned by the grouped form; controls trail.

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
| | | To do | `statusCategory = "To Do"` | P24 |
| | | In progress | `statusCategory = "In Progress"` | P24 |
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
| — | Sort | newest updated first | `ORDER BY updated DESC`, or a sort kept as written (A37) | OD-Q3, A37 |

Values in lists are always double-quoted, with `\` and `"` escaped by a backslash (A31). The defaults write exactly `DefaultQuery.myOpenIssues`: `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC` (OD-Q3, OD-Q7), and are stored as `""` (OD-S1).

**A query must restrict something (A28, P26).** When every facet is at its "any" value, no saved filter is set and nothing is kept, the builder writes nothing and shows the "needs a filter" row (§3.2).

**Presets (OD-Q3).** Each is a complete builder state; choosing one replaces every facet.

| Preset | Assigned to | Status | Due | Watching | Reported by me | Updated in the last 7 days | Writes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| My open issues (default) | Me | Unresolved | Any | off | off | off | `""` (runs `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC`) |
| Reported by me | Anyone | Unresolved | Any | off | on | off | `resolution = Unresolved AND reporter = currentUser() ORDER BY updated DESC` (A32) |
| Watching | Anyone | Unresolved | Any | on | off | off | `resolution = Unresolved AND watcher = currentUser() ORDER BY updated DESC` (A32) |
| Recently updated | Me | Any status | Any | off | off | on | `assignee = currentUser() AND updated >= "-7d" ORDER BY updated DESC` |

Projects, Issue types and Priority are empty and no saved filter is set in every preset.

**Saved filters (OD-Q4).** Choosing a starred filter from "Start from" sets the state to that filter alone: saved filter set, Assigned to "Anyone", Status "Any status", every other facet at its default, which writes `filter = <id> ORDER BY updated DESC`, so the list shows the filter's own issues. The facets can then narrow it (for example `filter = 10100 AND assignee = currentUser() ORDER BY updated DESC`); "Start from" then reads "Custom" and the saved-filter row (E7.5) keeps the filter visible with "Remove saved filter".

**"Start from" selection.** The pop-up shows a preset's name when the builder state equals that preset exactly, a saved filter's name when the state equals that filter alone, and "Custom" otherwise (including any state with kept conditions or a kept sort).

### 2.4 Lists loaded from Jira

Every request goes through `JiraEndpoints` to the configured host with the existing auth headers (P14), closure-based (`AGENTS.md`). Lists load in parallel when Settings opens with a site and a credential present, after a successful "Check connection", and when the network returns; they live only while the window is open (P12).

| List | Cloud (REST v3) | Server / Data Center (REST v2) | Order and de-duplication |
| --- | --- | --- | --- |
| Projects | `GET /rest/api/3/project/search?orderBy=name&maxResults=100`; when `isLast` is false, typing in the search field runs `query=<text>` 300 ms after the last keystroke; chosen keys not on the first page are fetched with `keys=` (up to 50) so their names show; a 404 means no project matches (P21, A35) | `GET /rest/api/2/project`, once, filtered locally (P21, A35) | by name; key shown trailing in secondary text |
| Issue types | `GET /rest/api/3/issuetype` (P22) | `GET /rest/api/2/issuetype` (P22) | by name; one row per name, case-insensitive (A34) |
| Priority | `GET /rest/api/3/priority/search?maxResults=50`, following pages until `isLast` (P23) | `GET /rest/api/2/priority` (P23) | Jira's order; one row per name (A34) |
| Saved filters | `GET /rest/api/3/filter/favourite` (P25) | `GET /rest/api/2/filter/favourite` (P25) | by name |
| A saved filter in use but not starred | `GET /rest/api/3/filter/{id}` for its name (P25) | `GET /rest/api/2/filter/{id}` (P25) | — |

Status choices are fixed (OD-Q2), so `/statuscategory` (P24) is not requested.

**Multi-select popover** (Projects, Issue types, Priority). Opens from the row button, arrow toward the button, 300 pt wide, list up to 360 pt tall. A system search field leads (always for Projects; for the other two only when the list has more than 12 items), focused when the popover opens. Then an "Any {noun}" row, checked when nothing is chosen, which clears every choice; then the chosen items in the order chosen; then the rest. Each row is a checkbox: name, and for projects the key in secondary text. Every toggle writes the query at once (OD-S1). The popover closes with Esc, Return, a click outside, or the row button; focus returns to the row button. A value read from a stored or pasted query is matched to the list by key, then name, then id (projects) or by name, then id (issue types, priorities), and is written back as it was read, so reading never changes what a condition means. A chosen value that the loaded list does not contain stays listed and checked, marked "not found on {site}", so it can be removed.

### 2.5 Jira search: paste, Edit in Jira, Advanced

**Paste (OD-Q5).** Clicking "Paste" reads the clipboard text, trims it, and reads it locally (`PastedSearch`, §6); the link is never fetched (A33).

| The clipboard holds | Result |
| --- | --- |
| A link on the configured site with a `jql` (or `jqlQuery`) parameter | That JQL is read like a stored query (§2.6) and replaces the query |
| A link on the configured site with a positive `filter` id and no `jql` | The builder becomes that saved filter alone (§2.3) |
| Text that is not a link and contains a JQL operator (`=`, `!=`, `~`, `<`, `>`, `in`, `is`, `was`, `changed`) | Read as JQL and replaces the query |
| A link on another host, or on this host under another path than the configured Server URL | Nothing changes; §3.5 copy |
| A link on the configured site with neither parameter (an issue, a board) | Nothing changes; §3.5 copy |
| Anything else | Nothing changes; §3.5 copy |

A paste that replaces the query shows a receipt with Undo under the paste row (§3.5).

**Edit in Jira.** Opens the effective query in Jira's search, `<base>/issues?jql=<encoded>` (P8 route), including a `filter = <id>` clause when one is set. Nothing comes back automatically; the footnote says to paste the link back.

**Advanced (OD-Q6).** The field shows the query JiraBar sends, `DefaultQuery.effective(jql)`: the stored text as it is (opening never rewrites it), which after any change is the builder's generated text. Typing saves as typed (debounced, as today). The facets do not change while the field has focus; when focus leaves the field (Tab, a click elsewhere, or Return; Option-Return inserts a line break), the text is read again (§2.6) and the builder shows the result: filters, partly filters, or as written. Emptying the field stores `""`, which is "My open issues" (OD-Q7).

### 2.6 Storage and the save check (OD-S1)

The builder has no key of its own and nothing is encoded in the query. Every state is read from, and written to, the existing `jql` string by pure `Core/` logic.

| Moment | Rule |
| --- | --- |
| Settings opens | Read the stored `jql` (§6 reader). Empty or white space reads as the defaults (OD-Q7). The result is filters, partly filters (the conditions and sort the filters cannot show are kept and listed), or as written. Opening never writes. |
| An existing user's stored query, first open after this change | The same rule; there is no migration step. A query that maps opens as filters; one that partly maps opens as filters with the "Also in your query" row; one that does not map opens as written with Advanced expanded. Nothing is rewritten until the person changes something. |
| A facet changes | Write the generated text at once, or `""` when the state equals the defaults. Kept conditions and a kept sort are written back unchanged. When the state restricts nothing, write nothing (A28). |
| "Start from", paste, or "Start over" | Replace the whole state, write as above, and show a receipt with Undo that names any kept conditions it removed. |
| Undo | Write the previous stored text back exactly, and read it again. Available until the next change or until the window closes. |
| Advanced text committed | Store the typed text as typed (`""` when it reads as the defaults), then read it again. |
| Save check | One second after the last write, run one search with the saved query and `maxResults=1` (A36), through the same client as "Check connection" (A13). The result shows in the receipt (§3.3) and counts as the latest check of the query part of the status block. It never shows a count (owner). |

---

## 3. State matrix

### 3.1 Connection

| State | Trigger | E1 status block | Inline (beside the field) | A1 Check connection |
| --- | --- | --- | --- | --- |
| Not set up | site or credential missing; on Server the placeholder default `https://jira.example.com` counts as a missing site (the same rule as the issue window). An empty query is not missing: it runs "My open issues" (OD-Q7). | `circle.dashed` "Not connected yet" / "Add {missing parts} below." where missing parts lists "your Jira site" and the credential / E3 links per missing part | none until the field is left empty after editing | enabled; on press names the empty fields |
| Not checked yet | values present, no attempt since they changed | "Not checked yet" | none | enabled |
| Checking | check in flight | progress "Checking {site}…" | none | label "Checking…", same width, repeats ignored |
| Connected | probe and search succeed | `checkmark.circle` "Connected to {site}" / "{n} issues · updated {age}" | result line "Connected · {time}" | enabled |
| Sign-in rejected | 401, or a Server response with `X-AUSERNAME: anonymous` (P11, P19) | "Jira didn't accept this {credential}" / E3 "Update {credential}" | under the token field: "Jira didn't accept this {credential}." then, on Cloud, "Check the email, or paste a new token."; on Server, "Paste a new one." | enabled |
| Access refused (Server) | 403 | "Jira refused access" / E3 "Update {credential}" | under the token field: "Jira refused access. Check the account and its permissions." | enabled |
| Site unreachable | DNS, connect, timeout | "Can't reach {site}" / "Check the address, or your connection." / E3 "Check site" | under the site field | enabled |
| Site invalid (Cloud) | org name fails the letters, digits and hyphens rule (P14) | "The site name isn't valid" | "Site names use letters, numbers and hyphens only." | enabled; explains on press |
| Site invalid (Server) | not an http or https address with a host, or has a query or fragment (`JiraEndpoints`) | "The Jira URL isn't valid" | "Enter the full address, starting with https:// or http://." | enabled; explains on press |
| Offline | no network | "You're offline" / "Settings are saved. JiraBar checks again when you're back online." (automatic recovery, `menu-bar-popover` §2.7.3) | none | enabled; result "Offline · {time}" |
| Account not confirmed | probe and search succeed, but JiraBar cannot tell who is signed in (`menu-bar-popover` §2.5: Cloud `/myself` without an `accountId`; Server with no `X-AUSERNAME`, no username and `/rest/api/2/myself` failing) | `person.crop.circle.badge.questionmark` "Connected, but JiraBar can't tell which issues are yours" / E3 "Add username" (Server token) or "Update {credential}" (Cloud, Server basic) | Server token: under Username, "Your Jira server doesn't say who is signed in with this token. Add your Jira username so JiraBar can mark your issues."; otherwise under the token field, "Jira didn't say which account this {credential} belongs to. Check it, or paste a new one." | enabled; a check after adding the username re-runs the identity check |
| Query rejected | 400 with `errorMessages` (P16), from a sync, "Check connection" or the save check | "Jira couldn't run your query" / E3 "Edit query" | the receipt (§3.3) with Jira's message | enabled |
| No issues match | search succeeds with 0 issues | "Connected to {site}" / "No issues match “{Start from name}” · updated {age}", or "No issues match these filters · updated {age}" when "Start from" reads "Custom" | none | enabled |
| Capped | more match than the limit (P3) | "Connected to {site}" / "Showing the first {n} issues · updated {age}" | under the limit: "More issues match than JiraBar shows. Raise the limit to see more." | enabled |
| Limit invalid | not a whole number of 1 or more (A14) | unchanged | "Enter a whole number of 1 or more." (last valid value stays saved) | enabled |
| Keychain write failed | `CachedSecret.set` returns false | unchanged | under the token field: "Couldn't save the {credential} to your Keychain. Try again." | enabled |
| Jira server error | 5xx | "Jira returned an error ({code})" | result line with time | enabled |

### 3.2 How the query reads (E7)

| Reading | When | Start from | Facet rows | Exception row (E7.5) | Advanced at open |
| --- | --- | --- | --- | --- | --- |
| Default | `jql` empty or white space, or text that reads as the defaults (OD-Q7) | "My open issues" | the defaults | none | collapsed |
| A preset | the state equals a preset | its name | that preset's values | none | collapsed |
| A saved filter | the state is one saved filter alone | the filter's name | Anyone, Any status, the rest default | "Saved filter" row: the filter's name, "Remove saved filter" | collapsed |
| Filters | every condition maps to a facet | "Custom" | the values read | the saved-filter row if a filter is set | collapsed |
| Partly filters | at least one condition maps and at least one condition, or the sort, does not | "Custom" | the values read | "Also in your query" with each kept condition as written, one per line, and "Sorted by: {sort}" when a sort is kept; footnote "The filters can't show these. JiraBar keeps them and sends them to Jira. Change them under Advanced." | collapsed |
| As written | the query uses OR or NOT between conditions; or none of its conditions maps; or JiraBar can't read it (unbalanced quotes or brackets) | "Custom" | replaced by the statement row | `info.circle` "Your query can't be shown as filters." then the reason: "It uses OR or NOT between conditions." / "None of its conditions match a filter." / "JiraBar can't read it." then "It runs exactly as written; edit it under Advanced." and "Start over replaces it with “My open issues”." with the "Start over" button (A9) | expanded |
| Needs a filter | the state restricts nothing (A28) | "Custom" | the values chosen | `exclamationmark.triangle` "Choose at least one filter. JiraBar doesn't search every issue at once." then "Not saved. JiraBar keeps showing the issues from before this change." | unchanged |

A saved filter that is in use but not starred shows its name from `GET /filter/{id}` and, under it, "Not in your starred filters." A saved filter Jira cannot return (Cloud 400, or any failure on Server) shows "Saved filter {id}" and, under it, "Jira can't find this filter. It may have been deleted, or it's no longer shared with you." with "Remove saved filter"; Jira's own message also appears in the receipt when the save check runs.

### 3.3 The save check receipt (E7.6)

| State | Trigger | Receipt |
| --- | --- | --- |
| None | Settings just opened; nothing changed yet | no line |
| Saving and checking | a write happened; the check is pending or in flight | small progress, "Saved · checking with Jira…" |
| Accepted | the check search answers 200 | `checkmark.circle` "Jira accepts this query." |
| Rejected | the check search answers 400 | `exclamationmark.triangle` "Jira didn't accept this query: {Jira's first message}" and, when there are more, " (and {n} more)", with every message as the tooltip and accessibility value (A38); E1 shows "Jira couldn't run your query" with E3 "Edit query" |
| Not checked: offline | no network | `wifi.slash` "Saved. JiraBar checks it with Jira when you're back online." (and runs the check then) |
| Not checked: not connected | site or credential missing | "Saved. Jira checks it once JiraBar is connected." |
| Not checked: sign-in | 401 or 403 | "Saved. Jira can check it once your sign-in works." (the sign-in state in §3.1 carries the fix) |
| Not checked: server error | 5xx or timeout | "Saved. Jira couldn't check it right now ({code})." |
| Not saved | the state restricts nothing | no receipt; the "needs a filter" row (§3.2) says it |

A replacement receipt ("Start from", "Start over") sits on the same line before the check result and carries Undo: "Now showing “{name}”." plus, when it removed kept conditions, "Removed: {conditions, comma-separated}." and "Undo". "Start over" reads "Now showing “My open issues”. Removed your query: {its first 80 characters}…" with "Undo". After Undo: "Put back your previous query." with no button.

### 3.4 Lists (Projects, Issue types, Priority, Saved filters)

`{noun}` is "projects", "issue types", "priorities" or "saved filters".

| State | Trigger | Row button or menu item | Inside the popover (or as a disabled menu item for saved filters) |
| --- | --- | --- | --- |
| Not available yet | no site or credential | shows the current choices (from the stored query) | "Add your Jira site and sign in to choose {noun}." |
| Loading | request in flight | current choices | small progress, "Loading {noun}…"; chosen items stay listed and can be unchecked |
| Loaded | 200 with items | current choices | the list |
| Long | Cloud projects with more than the first 100 | current choices | footer "Type to search all projects." |
| Searching | Cloud project search in flight | current choices | small progress beside the search field, "Searching…" |
| No match | search finds nothing (a Cloud project search 404 counts, P21) | current choices | "No {noun} match “{text}”." |
| Failed | 5xx or timeout | current choices | "Couldn't load {noun} from {site}." and "Try again" (A8) |
| Offline | no network | current choices | "You're offline. The list loads when you're back online." (reloads automatically) |
| Needs sign-in | 401 or 403 | current choices | "Jira didn't accept your sign-in, so {noun} can't load. Fix it under Sign-in." |
| Empty | 200 with no items | current choices | projects: "This account can't see any projects on {site}."; issue types: "Jira returned no issue types for this account."; priorities: "Jira returned no priorities."; saved filters: "No saved filters. Star a filter in Jira to list it here." |
| A choice Jira no longer has | a chosen value is not in the loaded list | the value as written | the value, checked, with "not found on {site}"; Jira's check names the problem when it rejects the query |

### 3.5 Paste receipts (E10.1)

| State | Receipt (replaces the row's footnote until the next change) |
| --- | --- |
| Filled | "Filled the filters from your link." or "…from your query." and "Undo" |
| Filled partly | "Filled the filters from your link. 1 condition the filters can't show is kept and listed above." (plural: "{n} conditions … are kept") and "Undo" |
| Used as written | "Used the query from your link as written. It can't be shown as filters, so it's open under Advanced." (for raw JQL: "Used your query as written. …") and "Undo" |
| A saved filter link | "Now showing saved filter “{name}”." (or "saved filter {id}" until its name loads) and "Undo" |
| Replaced kept conditions | any of the above, followed by "Removed: {conditions, comma-separated}." |
| Another site's link | "This link is for {host}, not {site}. Nothing changed." For a saved filter link: "This saved filter is on {host}, not {site}. Nothing changed." Nothing is sent to {host} (P14). |
| A link with no search | "That link doesn't contain a search. Copy the link from Jira's search results or a saved filter. Nothing changed." |
| Not a Jira link or query | "That doesn't look like a Jira link or a JQL query. Nothing changed." |
| Empty clipboard | the system dims "Paste"; the footnote stays |
| After Undo | "Put back your previous query." |

### 3.6 Extremes

| Extreme | Treatment |
| --- | --- |
| Zero | no projects, types, priorities or saved filters: §3.4 Empty; no issues match: §3.1 |
| One | singular copy: "1 condition … is kept"; summary shows the one name |
| Many | summaries "{first} and {n} more"; the popover scrolls |
| Very many | Cloud projects page and search (A35); Server filters one large list locally |
| Null | a project without a name shows its key; a filter `GET` that fails shows "Saved filter {id}" |
| Very long strings | names truncate in the middle on the row button, with the full text as tooltip and accessibility value; kept conditions and Jira's messages wrap and never truncate |

---

## 4. Copy

`{credential}` follows the issue window: "email and API token" (Cloud), "personal access token" (Server PAT), "username and password" (Server basic).

| Kind | Final copy |
| --- | --- |
| Section headers | "Jira site", "Sign-in", "Issues", "Jira search", "Updates" |
| Field labels | "Site" (Cloud), "Jira URL" (Server), "Email", "API token", "Sign in with", "Username", "Token", "Password", "Start from", "Assigned to", "Status", "Projects", "Issue types", "Priority", "Due", "Watching", "Reported by me", "Updated in the last 7 days", "Saved filter", "Also in your query", "Show up to … issues", "From a Jira link or query", "JQL", "Check every" |
| Choices | Start from: "My open issues", "Reported by me", "Watching", "Recently updated", "Saved filters" (section), "Custom". Assigned to: "Me", "Unassigned", "Anyone". Status: "Unresolved", "To do", "In progress", "Done", "Any status". Due: "Any", "Overdue", "Next 7 days". Lists: "Any project", "Any type", "Any priority". |
| Buttons and links | "Check connection", "Checking…", "Get API token", "Paste", "Edit in Jira", "Advanced", "Remove saved filter", "Undo", "Try again", "Start over" |
| Footnotes | "Includes overdue issues." (Next 7 days); "Newest updated first." (builder); "“Needs you” checks only the issues shown." (limit); "Copy a search or saved filter link from Jira, or a JQL query, then click Paste."; "Opens this search in Jira. Changes you make there stay in Jira until you paste the link here."; "This is the query JiraBar sends to Jira. You don't need to edit it: the filters write it for you. Leave it empty to use “My open issues”."; "The filters update when you finish editing." (while editing); Keychain note "Saved in your Keychain. Sent only to {site}." (P14) |
| Existing footnotes kept verbatim | "Generate an API Token in your Atlassian account settings." (link), "Generate a Personal Access Token in your Jira profile settings. Available on Jira Server 8.14+ and Data Center.", "Basic authentication using your Jira username and password. For older Jira Server instances." |
| Removed copy | "Use advanced search in Jira to create a JQL query and then paste it here." (asked the person to write a query, OD-Q1); "JQL Query:" |
| State copy | final in §3.1 to §3.5 |

---

## 5. Keyboard and VoiceOver

**Keyboard.**

- Tab order follows the reading order: E3 links → site → sign-in fields → "Check connection" → "Start from" → "Assigned to" → "Status" → "Projects" → "Issue types" → "Priority" → "Due" → the three switches → exception-row buttons ("Remove saved filter", "Start over") → "Undo" when shown → limit → "Paste" → "Edit in Jira" → "Advanced" → the JQL field (when expanded) → "Check every". With macOS Keyboard navigation off, Tab moves between text fields only, as in every Mac app; with it on, every control is reached. VoiceOver reaches everything either way.
- Segmented "Assigned to": ← and → change the choice. Pop-ups: Space opens, arrows move, Return chooses, Esc closes without change. Switches: Space.
- Multi-select popover: Space or Return on the row button opens it with focus in the search field (or on the first row when there is no search field); typing filters; ↓ moves into the list; ↑ and ↓ move between rows; Space checks or unchecks the focused row; Esc or Return closes it and returns focus to the row button. No keyboard trap.
- "Advanced": Space or Return toggles it. In the JQL field, Return or Tab finishes editing (the filters update); Option-Return inserts a line break.
- "Undo" is reachable by Tab while shown; it is not bound to ⌘Z, which stays with the text fields.
- Esc closes the window when no popover or menu is open (⌘W also). Return runs "Check connection" only while a sign-in field has focus.

**VoiceOver.**

- E1 is the window's heading (`accessibilityHeading(.h1)`); section headers are headers; "Advanced" is a disclosure triangle read with its state ("Advanced, collapsed").
- Every control has a visible label through `LabeledContent` or the form row; secure fields keep "API token", "Token" or "Password" labels (existing).
- "Start from": "Start from, My open issues, pop-up button". "Assigned to": the segmented control reads its label and the selected segment. Multi-select buttons: label "Projects", value the full selection ("Mobile App, Web Platform"), hint "Opens a list of projects to choose from." Popover rows: checkboxes "Mobile App, MOB, checked"; the search field is labelled "Search projects"; the "not found" mark reads "Mobile App, not found on acme.atlassian.net, checked". Switch hints: "Only issues you're watching.", "Only issues you reported.", "Only issues updated in the last 7 days."; the Due picker's hint is "Includes overdue issues." while "Next 7 days" is chosen.
- Exception rows: "Also in your query" reads each kept condition as its value; the statement row reads as one element with its reason, then the "Start over" button with the hint "Replaces your query with My open issues."; the saved-filter row reads "Saved filter, Team sprint".
- Announcements (`AccessibilityNotification.Announcement`, `A11Y-08`): a check result (the E1 sentence); the save check's outcome ("Jira accepts this query." or "Jira didn't accept this query: …"); list failures and empty lists when the popover is open; every receipt ("Filled the filters from your link.", "Now showing “Watching”.", "Put back your previous query."). Changing a facet announces nothing beyond the control's own value change until the check returns.
- Inline errors sit directly under their field and are also set as the field's accessibility hint (`A11Y-12`).
- Colour independence: every state has its symbol and sentence.
- Reduce Motion: no animation beyond system control, popover and disclosure transitions, which follow the system setting.
- Verification is blocked until rendered (specification only).

---

## 6. Architecture

| Layer | Type | Responsibility |
| --- | --- | --- |
| Domain (`Core/`) | `ConnectionStatus` | pure judgment from `SyncState` + the last check result (including the save check) → state from §3.1 and an ordered problem list with `SettingsField` targets |
| Domain | `SettingsField` | site, jiraURL, email, username, credential, issues, advancedQuery, limit; shared with `Route.settings(focus:)`. `issues` focuses "Start from"; `advancedQuery` expands Advanced and focuses the field. |
| Domain | `ResultLimit` | parse and validate the `maxResults` string (whole number ≥ 1) |
| Domain | `IssueFilter` | the builder state: `savedFilterID: Int?`, `assignee` (`.me`, `.unassigned`, `.anyone`), `status` (`.unresolved`, `.toDo`, `.inProgress`, `.done`, `.any`), `projects`, `issueTypes`, `priorities` (ordered, unique values), `due` (`.any`, `.overdue`, `.next7Days`), `watching`, `reportedByMe`, `updatedInLast7Days`, `keptConditions: [String]`, `keptSort: String?`; `static let defaults`; `isUnrestricted` |
| Domain | `IssueFilterJQL` | `read(_ stored: String) -> IssueFilterReading` and `write(_ filter: IssueFilter) -> String?` (`""` for the defaults, `nil` when unrestricted); `text(_:)` for the Advanced field and "Edit in Jira". `IssueFilterReading` is `.filters(IssueFilter)`, `.partly(IssueFilter)` or `.asWritten(AsWrittenReason)` with reasons `.orOrNot`, `.noFilterMatches`, `.unreadable`. |
| Domain | `JQLClauses` | the tokenizer: splits the text into top-level `AND` conditions and an `ORDER BY`, outside quotes and brackets; recognises the spellings in the reader table below; quotes and escapes values (A31) |
| Domain | `QueryPreset` | `myOpenIssues`, `reportedByMe`, `watching`, `recentlyUpdated` → `IssueFilter` (§2.3); `matching(_:)` for "Start from" |
| Domain | `PastedSearch` | `read(_ text: String, site: JiraEndpoints) -> PastedSearch`: `.jql(String)`, `.savedFilter(Int)`, `.otherSite(host: String, isSavedFilter: Bool)`, `.noSearch`, `.notJiraText` (§2.5, A33) |
| Presentation | `SettingsSummary` | E1, E2, E3, exception rows, receipts and inline copy for every state in §3; unit-tested like `PopoverSummary` |
| Presentation | `FacetListState<Item>` | `.notAvailable`, `.loading`, `.loaded(items, hasMore:)`, `.searching`, `.failed`, `.offline`, `.needsSignIn`, `.empty`; with the copy in §3.4 |
| App | `ConnectionChecker` | replaces `JiraTokenValidator`: closure-based `JiraClient.validateCredentials` (P11) then one search with `maxResults=1`; reports a `SyncFailure` or success; never a count (A13) |
| App | `QueryCheck` | the save check (§2.6, A36): debounced one second, cancels a pending check when the query changes again |
| App | `FacetCatalog` | loads the four lists (§2.4) through new `JiraEndpoints` routes for the configured host (P14); Cloud and Server paths kept explicit (`AGENTS.md`) |
| App | `SettingsView` + `StatusSection`, `SiteSection`, `SignInSection`, `IssuesSection`, `JiraSearchSection`, `UpdatesSection`, `MultiSelectPopover` | `Form` with `.formStyle(.grouped)`; existing `@Default` and `@FromKeychain` bindings; existing `DebounceTextField` for site and URL |
| App | `AppDelegate.openSettingsWindow(focus:)` | today's `openPreferencesWindow` with the new title and a focus parameter |

No new Defaults or Keychain keys (OD-S1): the builder reads and writes the existing `jql` string; the Advanced disclosure state, Undo's previous text and the loaded lists are view state (`@State`), never stored. Existing key names unchanged.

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
| Sort | `ORDER BY updated DESC`, or no `ORDER BY`, reads as the builder's sort; anything else is kept as written (A37) |

Anything else at the top level (another field, another operator or value, a bracketed group) is a kept condition, in its original text and order. A top-level `OR` or `NOT`, a text where no condition maps, or a text JiraBar cannot tokenize reads as written.

### 6.2 Unit-test matrix (hostless, `Core/`)

| ID | Input | Expected | Rule |
| --- | --- | --- | --- |
| RT-01 | `""` | `.filters(.defaults)`; `write(.defaults) == ""` | OD-Q7, OD-S1 |
| RT-02 | `"  \n "` | `.filters(.defaults)` | OD-Q7 |
| RT-03 | `DefaultQuery.myOpenIssues` | `.filters(.defaults)`; `text(.defaults) == DefaultQuery.myOpenIssues` byte for byte | OD-Q3 |
| RT-04 | `assignee=currentUser() and resolution = unresolved order by updated desc` | `.filters(.defaults)` | A29 |
| RT-05 | `assignee = currentUser() AND resolution = Unresolved` (no sort) | `.filters(.defaults)`; the next write stores `""` | A37 |
| RT-06 | each `QueryPreset` | `text(preset.filter)` equals the "Writes" column in §2.3 (`""` for My open issues); `read` of that text returns the preset's state; `matching` returns the preset | OD-Q3, A32 |
| RT-07 | Status To do, In progress, Done, Any status with the other defaults | `assignee = currentUser() AND statusCategory = "To Do" ORDER BY updated DESC`; `… statusCategory = "In Progress" …`; `… statusCategory = Done …`; `assignee = currentUser() ORDER BY updated DESC` | OD-Q2, P24 |
| RT-08 | Assigned to Unassigned; Anyone (other defaults) | `assignee is EMPTY AND resolution = Unresolved ORDER BY updated DESC`; `resolution = Unresolved ORDER BY updated DESC` | OD-Q2, P27 |
| RT-09 | Due Overdue; Next 7 days (other defaults) | `assignee = currentUser() AND resolution = Unresolved AND duedate < startOfDay() ORDER BY updated DESC`; `… AND duedate <= endOfDay("+7d") ORDER BY updated DESC` | OD-Q8 |
| RT-10 | Projects `[ABC]`; `[ABC, MOB]`; Issue types `[Bug, Story]`; Priority `[High]` | `project = "ABC"`; `project in ("ABC", "MOB")`; `type in ("Bug", "Story")`; `priority = "High"`, each in its place in the order | OD-Q2, A31 |
| RT-11 | saved filter 10100 alone; with Assigned to Me | `filter = 10100 ORDER BY updated DESC`; `filter = 10100 AND assignee = currentUser() ORDER BY updated DESC` | OD-Q4 |
| RT-12 | every facet set | `filter = 10100 AND assignee = currentUser() AND resolution = Unresolved AND project in ("ABC", "MOB") AND type = "Bug" AND priority in ("Highest", "High") AND duedate <= endOfDay("+7d") AND watcher = currentUser() AND reporter = currentUser() AND updated >= "-7d" ORDER BY updated DESC` | clause order |
| RT-13 | property: every state over Assigned to (3) × Status (5) × Due (3) × the three switches (8) × Projects, Issue types and Priority each none, one or two values (27) × saved filter none or one (2): 19,440 states | `read(text(s)) == .filters(s)` and every text is distinct, except the one unrestricted state, for which `write` returns `nil` | OD-S1 round trip |
| RT-14 | `space = ABC`, `issuetype = Bug`, `workType in (Bug)`, `due < startOfDay()`, `dueDate <= endOfDay("+7")`, `updated >= -7d`, `updated >= "-1w"`, `assignee in (currentUser())`, `statusCategory = 'To Do'`, `filter = "10100"`, values unquoted and single-quoted | each maps to the same facet value as its canonical spelling | P27, A29, A30 |
| RT-15 | an issue type named `Bug "legacy"` | writes `type = "Bug \"legacy\""`; reads back to the same name | A31 |
| RT-16 | `assignee = currentUser() AND sprint in openSprints() ORDER BY updated DESC`, then Watching turned on | `.partly` with Me, Any status, kept `["sprint in openSprints()"]`; the write is `assignee = currentUser() AND watcher = currentUser() AND sprint in openSprints() ORDER BY updated DESC` | OD-Q6 |
| RT-17 | `project = ABC ORDER BY duedate ASC` | `.partly` with Anyone, Any status, Projects `[ABC]`, kept sort `duedate ASC`; writes `project = "ABC" ORDER BY duedate ASC` | A37 |
| RT-18 | `statusCategory != Done`, `statusCategory in ("To Do", "In Progress")`, `resolution is EMPTY`, `assignee was currentUser()`, `project != ABC`, `updated >= -14d`, `duedate <= endOfDay("+3d")`, `filter = "Team sprint"`, each beside `assignee = currentUser()` | `.partly`; each kept exactly as written | OD-Q6 |
| RT-19 | `assignee = currentUser() AND assignee is EMPTY AND resolution = Unresolved` | `.partly`: assignee Me; `assignee is EMPTY` kept | OD-Q6 |
| RT-20 | `(project = ABC OR project = MOB) AND assignee = currentUser()` | `.partly`: Me; `(project = ABC OR project = MOB)` kept | OD-Q6 |
| RT-21 | `summary ~ "this AND that" AND assignee = currentUser()` | `.partly`: Me; `summary ~ "this AND that"` kept (no split inside quotes) | tokenizer |
| RT-22 | `assignee = currentUser() OR reporter = currentUser()`; `NOT project = ABC`; `sprint in openSprints() ORDER BY rank`; `summary ~ "oops` | `.asWritten(.orOrNot)`; `.asWritten(.orOrNot)`; `.asWritten(.noFilterMatches)`; `.asWritten(.unreadable)` | OD-Q6 |
| RT-23 | `ORDER BY updated DESC`; the all-any state | `.filters` with `isUnrestricted == true`; `write` returns `nil` | A28, P26 |
| RT-24 | kept conditions with unusual spacing and case | written back byte for byte, in their original order, after any facet change | OD-Q6 |
| RT-25 | the defaults reached through a preset, "Start over", or facet changes | `write` returns `""` each time | OD-S1 |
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

---

## 7. Build placement

Phase 4 of the plan in `.considered/menu-bar-popover/DESIGN.md` §7. Until then the slice links to the existing Preferences window. The `Core/` reader, writer, presets and paste reader (§6) can land first with their tests (§6.2), since nothing calls them until the view does. A fixtures preview of every §3 state is part of phase 1 so both surfaces share `SyncFailure` copy.

## 8. Supersession ledger (owner's design versus this proposal)

| ID | Owner's current version | Proposal version | Recommendation |
| --- | --- | --- | --- |
| T-1 | Window title "Preferences"; menu item "Preferences..." | "JiraBar Settings"; "Settings…" | proposal (macOS naming) |
| T-2 | Centered `Form` with spacers | Grouped `Form` with five sections under a status block | proposal |
| T-3 | "Test" button with an icon-only valid or invalid result | "Check connection" with a text result and time, and the status block | proposal |
| T-4 | Labels with colons: "Org Name:", "API Token:", "Auth Type:", "JQL Query:", "Max Results:", "Refresh Rate:" | "Site", "API token", "Sign in with", the Issues facets, "Show up to … issues", "Check every" | proposal |
| T-5 | JQL hint: "Use advanced search in Jira to create a JQL query and then paste it here." | Removed: it asks the person to write a query. "Paste" and "Edit in Jira" carry the same round trip without writing one | owner decision (OD-Q1, OD-Q5) |
| T-6 | Segmented "Jira Cloud" / "Self-Hosted / Server" | kept | unchanged |
| T-7 | Refresh options 1, 5, 10, 15, 30 minutes | kept | unchanged |
| T-8 | Debounced site fields; Keychain-backed secure fields | kept | unchanged |
| T-9 | Username field shown only for "Username & Password" | Also shown, as optional, for a Personal Access Token (same `jiraServerUsername` key), so "Needs you" works on a server that does not report the signed-in user | proposal (remedy for the account-not-confirmed state) |
| T-10 | One free-text "JQL Query:" field; since OD-Q7 its placeholder shows the default query | "Start from" (presets and starred saved filters), nine facets, Paste and "Edit in Jira"; the JQL field stays only under a collapsed "Advanced" disclosure | owner decision (OD-Q1 to OD-Q6, OD-S1) |

## 9. Outcomes served

| Outcome | Statement | Measure | Signal | Acceptance check | Confidence |
| --- | --- | --- | --- | --- | --- |
| O3 | Minimize the likelihood of acting on out-of-date issue data without knowing its age | settings closes with a connected state | log `settings.check` result | When a token is rejected, the developer can paste a new one and see "Connected" before closing the window. (hypothesis) | hypothesis |
| OD-Q1 (owner decision, not an outcome) | Choosing which issues JiraBar shows never requires typing JQL | every preset, saved filter and facet is reachable with the pointer or the keyboard without the Advanced field | log `settings.query.source` (preset, savedFilter, facet, paste, advanced) | When the list shows the wrong issues, the developer can choose "Watching" or a starred filter and see "Jira accepts this query." without opening Advanced. | owner decision |

## 10. Limitations

- Specification only; visual and accessibility gates are blocked until rendered.
- No count is shown for a query, by owner decision; "Check connection" and the save check report acceptance only (A13, A36).
- The filters' date boundaries are Jira's, not the Mac's local day (A25); "Unresolved" trusts the workflow's resolution (A26).
- Several JQL spellings rest on assumptions checked only by Jira's response: case-insensitive field names for `duedate` (A29), `project` on Cloud (A30), backslash escapes (A31). Jira's check names any clause it rejects.
- Link forms other than `/issues/?filter=` and the existing `/issues?jql=` route are assumed (A33).
- The capped-set guidance proposed in `menu-bar-popover` §8 Q9 stays open there; this surface states only "More issues match than JiraBar shows. Raise the limit to see more."
- The review packet (`REVIEW-PACKET.md`) is frozen for revision 5; the fresh critique has not run.

## 11. Open questions for the owner

- [ ] Should "Reported by me" and "Watching" show unresolved issues from anyone (A32)? Recommended: yes, as specified.
- [ ] Should the builder offer a sort choice, or always sort newest updated first and keep any other sort it reads (A37)? Recommended: no sort control.
- [ ] Should a Server query with no restriction also be refused (A28)? Recommended: yes, the same rule as Cloud.
