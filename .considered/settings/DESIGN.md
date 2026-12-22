# Design: settings window

**Surface id:** `settings`
**Status:** draft (specification only)
**Review status:** review packet frozen 2026-12-22 (`REVIEW-PACKET.md`, revision 4); fresh critique pending
**Updated:** 2026-12-22, revision 4: query filters and presets in the Issues section (owner decisions OD-Q1 to OD-Q3, `FRAME.md`), an empty query runs "My open issues" and is no longer a setup problem (OD-Q7), filters derived from the existing `jql` key with no new storage (OD-S1). Revision 3 (aligned with `menu-bar-popover` revision 3: Help destination (OD10), the account-not-confirmed state and its remedy, an optional username for a Server token, offline recovery copy (OD8). Earlier, revision 2: placeholder Server host counts as missing, one "Open Settings" label for issue-window remedies, credential naming, Help placement)
**Supersedes:** `JiraBar/Views/PreferencesView.swift` hosted by `AppDelegate.openPreferencesWindow`
**Chain:** `.considered/PRODUCT.md` → `.considered/JOBS.md` (hypothesis) → `FRAME.md` → `STRUCTURE.md` → `CONTRACT.md` (sidecar) → this file
**Hand:** `exception-feed`, `overview-and-drill`, `status-first`, `bbc-ceefax-level-one`, `cns-ghj4ft77/0` (skeleton only; native settings conventions own the window)

Behaviour marked `P#` or `R#` traces to `PRODUCT.md`; `A#` is a design assumption from `FRAME.md`. Sample values are illustrative.

---

## 1. Design contract

| Field | Contract |
| --- | --- |
| Primary situation | First launch, or the issue window reported a rejected token, unreachable site or rejected query (hypothesis arrival state). |
| Glance question | "Is JiraBar connected and syncing my issues?" answered by the status block at the top, before any field. |
| Primary action | **Check connection**: runs the existing credential probe (P11) and one search with the current query (A13), then updates the status block. |
| Detail destination | Each problem in the status block focuses the field that fixes it. "Preview in Jira" opens the query in Jira's issue search (P8 route); "Get API token" opens the Atlassian token page (existing link). |
| Freshness promise | The status block reads the same sync state as the issue window: "Updated {age}" is the last successful fetch. A check result carries its own time ("Connected · 12:04"). Before any check it says "Not checked yet", never "Connected". |
| Platform scope | macOS 26.0+. One window, single pane. Deferred: launch at login, credential removal control, multiple accounts. |
| State inventory | not set up, not checked yet, checking, connected, sign-in rejected, access refused (Server), site unreachable, site invalid, offline, query empty (runs "My open issues"), custom query, replacing a custom query, query rejected, query returns no issues, capped, limit invalid, Keychain write failed, Jira server error, account not confirmed. Matrix in §3. |

---

## 2. Layout specification

### 2.1 Window

| Piece | Specification |
| --- | --- |
| Host | `NSWindow` with `styleMask [.titled, .closable]` (minimize and zoom dimmed, per Apple's settings guidance), not resizable, title "JiraBar Settings" (Apple: a settings window without multiple panes is titled "App Name Settings"), `isReleasedWhenClosed = false`, `frameAutosaveName` so its position is remembered. Content: `NSHostingController(rootView: SettingsView(…))` with `sizingOptions = [.preferredContentSize]`. Width 500 pt, height to content. |
| Reuse | Existing behaviour (P13): a second open brings the same window forward; `NSApp.activate()` then `makeKeyAndOrderFront`. Closing reschedules the timer and refreshes (P2). |
| Entry points | ⌘, and the gear in the issue window; "Settings…" in the status item's secondary-click menu; the issue window's "Open Settings" buttons (one label for every remedy), each passing a `SettingsField` to focus, and ⌘, while a problem is shown, which focuses the same field. |
| Help | "JiraBar Help" (brief R6) is reached from the issue window's More menu and the status item's secondary-click menu, and opens `https://github.com/mamjed-cms/JiraBar#readme` (owner decision OD10, `menu-bar-popover` `FRAME.md`). This window adds no Help control. |
| Material | System window chrome (Liquid Glass applied by the system to the title bar on macOS 26); grouped `Form` on the system background. No custom glass. |

### 2.2 Zones and order

```
┌──────────────── JiraBar Settings ─────────────── 500 pt ─┐
│ E1  ✓ Connected to acme.atlassian.net                     │  P0 (.headline + symbol)
│ E2    12 issues · updated 2 min ago                       │  P2 (.footnote, secondary)
│ E3    (problems only) Update API token ›  Edit query ›     │  P2 (links, blocking order)
├───────────────────────────────────────────────────────────┤
│ Jira site                                                 │  section header (P4)
│  [ Jira Cloud | Self-Hosted / Server ]                    │  E4 P1
│  Site        https:// [acme        ] .atlassian.net       │
├───────────────────────────────────────────────────────────┤
│ Sign-in                                                   │
│  Email       [ you@example.com                 ]          │  E5 P1
│  API token   [ ••••••••••••••                  ]          │
│  Saved in your Keychain. Sent only to acme.atlassian.net. │
│  Generate an API Token (link = "Get API token") in your   │  E6 P3
│  Atlassian account settings.                              │
│  Connected · 12:04                  [ Check connection ]  │  A1
├───────────────────────────────────────────────────────────┤
│ Issues                                                    │
│  Find issues with  [ Filters | JQL ]          Presets ▾   │  E7 P1
│  Assigned to       You                                    │  E7 (fixed, A24)
│  Status            [ Unresolved               ▾ ]         │  E7
│  Due               [ Next 7 days              ▾ ]         │  E7
│                    Includes overdue issues.               │
│  Updated in the last 7 days                       [ ◯ ]   │  E7
│  Sort by           [ Due date, soonest first  ▾ ]         │  E7
│  assignee = currentUser() AND resolution = Unresolved AND │  E10 P3 (monospaced, secondary)
│  duedate <= endOfDay("+7d") ORDER BY duedate ASC, updated DESC
│  Returns 23 issues · JiraBar shows the first 10.  Preview in Jira ›
│  Show up to [ 10 ] issues                                 │  E8 P2
│  “Needs you” checks only the issues shown.                │
├───────────────────────────────────────────────────────────┤
│ Updates                                                   │
│  Check every [ 5 minutes ▾ ]                              │  E9 P2
└───────────────────────────────────────────────────────────┘
```

| Element | Spec |
| --- | --- |
| E1 status block | First `Section` with no header, outside the scrolling body when the window is taller than the screen. Symbol + one sentence, `.headline`. Symbols: connected `checkmark.circle`; not set up or not checked `circle.dashed`; checking small progress; problems use the same rail symbols as the issue window. |
| E2 | `.footnote` `.secondary` `.monospacedDigit()`; shows the last successful update from the shared sync state. |
| E3 | One link per problem, ordered site → sign-in → query; each sets focus to its field via `@FocusState`. Absent when nothing is wrong. |
| E4 | Segmented picker with the existing labels; Cloud site uses the existing "https:// [org] .atlassian.net" pattern; Server shows "Jira URL". |
| E5 | Cloud: Email, API token (`SecureField`). Server: "Sign in with" picker (Personal Access Token, Username & Password), Username (required for basic; for a token, shown as optional with the footnote "Optional. JiraBar uses it to find your issues when your server doesn't say who is signed in."), Token or Password. The optional username reuses the existing `jiraServerUsername` key, which token sign-in does not send (P20). Keychain note `.footnote`. Result line + A1 "Check connection" (`.borderedProminent`, default action when focus is not in the query field). |
| E6 | Existing help copy and link (Cloud) or existing Server footnotes. |
| E7 | Which issues. A segmented picker "Find issues with" (Filters, JQL) leads the section. **Filters side:** "Assigned to: You" (`LabeledContent`, fixed, A24), then the Status and Due pickers, the "Updated in the last 7 days" switch and the "Sort by" picker (§2.3), with a "Presets" pull-down (`Menu`, borderless) trailing on the "Find issues with" row: choosing a preset sets every filter at once, and a checkmark marks the preset the current filters match, if any. **JQL side:** `TextField(axis: .vertical)`, `lineLimit(3...5)`, `.body.monospaced()`, the default query as its placeholder (existing), the existing hint below. On both sides the result line follows after a check, with "Preview in Jira" trailing. |
| E8 | Integer field, 60 pt wide, between "Show up to" and "issues"; footnote states the consequence (`CONT-06`). Stored to the existing `maxResults` string key; invalid input is not saved. |
| E9 | Picker "Check every" with the existing values 1, 5, 10, 15, 30 minutes. |
| E10 | Filters side only: the query the filters send, read-only, `.footnote.monospaced()`, `.secondary`, selectable, wrapping (no truncation). It is the exact text "Preview in Jira" opens and Jira's error messages refer to. |

Spacing uses the grouped form's system metrics; no custom paddings beyond the 4 / 8 / 12 / 16 pt tokens shared with the issue window.

JQL side of the Issues section:

```
│ Issues                                                    │
│  Find issues with  [ Filters | JQL ]                      │  E7 P1
│  Query  [ project = ABC AND sprint in openSprints()      ]│  E7 (monospaced, 3–5 lines)
│  Returns 23 issues · JiraBar shows the first 10.  Preview in Jira ›
│  Use advanced search in Jira to create a JQL query and then paste it here.
│  Show up to [ 10 ] issues                                 │  E8 P2
```

### 2.3 Query filters

**Filters.** Every query the filters write starts with `assignee = currentUser()` (A24). The other clauses follow in this order, joined with ` AND `, then the sort.

| Filter | Choices (default first) | JQL clause |
| --- | --- | --- |
| Status (OD-Q1) | **Unresolved** | `resolution = Unresolved` |
| | To do | `statusCategory = "To Do"` |
| | In progress | `statusCategory = "In Progress"` |
| | Done | `statusCategory = Done` |
| | Any status (OD-Q2) | none |
| Due (OD-Q3) | **Any** | none |
| | Overdue | `duedate < startOfDay()` (due before today) |
| | Next 7 days | `duedate <= endOfDay("+7d")` (due on or before today + 7 days, overdue included); footnote under the picker while chosen: "Includes overdue issues." |
| Updated in the last 7 days (OD-Q2) | **off** | none |
| | on | `updated >= -7d` |
| Sort by | **Last updated, newest first** | `ORDER BY updated DESC` |
| | Due date, soonest first | `ORDER BY duedate ASC, updated DESC` |

The defaults write exactly `DefaultQuery.myOpenIssues` (OD-Q7): `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC`. There are 60 combinations (5 × 3 × 2 × 2), and each writes a different text. Jira evaluates the date functions on its side (A25); "Unresolved" depends on the workflow setting a resolution (A26).

**Presets** (part of E7). Each sets all four filters.

| Preset | Status | Due | Updated in the last 7 days | Sort by | Source |
| --- | --- | --- | --- | --- | --- |
| My open issues | Unresolved | Any | off | Last updated, newest first | OD-Q7 (the defaults) |
| Recently updated | Any status | Any | on | Last updated, newest first | OD-Q2 |
| Due in the next 7 days | Unresolved | Next 7 days | off | Due date, soonest first | OD-Q1, OD-Q3 choices |
| Overdue | Unresolved | Overdue | off | Due date, soonest first | OD-Q1, OD-Q3 choices |

**Storage (OD-S1).** The filters have no key of their own and nothing is encoded in the query.

| Moment | Rule |
| --- | --- |
| Settings opens | Take `DefaultQuery.effective(jql)`, trim it and collapse runs of white space to one space, and compare it with the text of each of the 60 combinations. A match opens the Filters side showing that combination; an empty `jql` therefore opens the defaults. No match opens the JQL side with the stored text (A27). |
| A filter or preset changes | Write that combination's text to `jql` at once, or `""` when it equals the defaults, so an empty key stays the one spelling of "My open issues". |
| Filters → JQL | Writes nothing. The field shows the stored text; when it is empty, the field is empty and shows the default query as its placeholder (existing). |
| JQL → Filters, stored query is a combination | Writes nothing; the filters show it. |
| JQL → Filters, stored query is not a combination | Asks first (§3 "Replacing a custom query"). "Replace Query" writes `""` and shows the defaults; "Cancel" stays on the JQL side with the query unchanged. |
| Typing on the JQL side | Saved as typed (existing). The side does not change while the window is open, even when the text becomes a combination. |

---

## 3. State matrix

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
| Query empty | `jql` is empty or white space (OD-Q7) | no problem; the window opens on the Filters side with the defaults ("My open issues") | JQL side with an empty field: the default query as the placeholder, and under the hint "Leave empty to show “My open issues”." | enabled; checks "My open issues" |
| Custom query | the stored query is not one of the filter combinations (§2.3) | no problem | the section opens on the JQL side; nothing extra | enabled |
| Replacing a custom query | "Filters" chosen while the stored query is custom | unchanged | alert on the window (sheet): title "Replace your JQL query?"; message "Filters can't show “{first 60 characters of the query}…”. Using filters replaces it with “My open issues”, and JiraBar can't bring it back."; buttons "Cancel" (default, Return and Esc) and "Replace Query" (destructive role) | enabled |
| Query rejected | 400 with `errorMessages` (P16) | "Jira couldn't run your query" / E3 "Edit query", which focuses the query field (JQL side) or the "Find issues with" picker (Filters side) | under the query field (JQL side) or under E10 (Filters side): Jira's first error message | enabled |
| Query returns none | search succeeds with 0 issues | "Connected to {site}" / "Your query returns no issues" | result line "Returns no issues" (JQL side) or "No issues match these filters." (Filters side) | enabled |
| Capped | more match than the limit | "Connected to {site}" / "{n} issues · updated {age}" | Server: "Returns 23 issues · JiraBar shows the first 10." Cloud: "Returns more issues than JiraBar shows (10)." | enabled |
| Limit invalid | not a whole number of 1 or more (A14) | unchanged | "Enter a whole number of 1 or more." (last valid value stays saved) | enabled |
| Keychain write failed | `CachedSecret.set` returns false | unchanged | under the token field: "Couldn't save the {credential} to your Keychain. Try again." | enabled |
| Jira server error | 5xx | "Jira returned an error ({code})" | result line with time | enabled |

---

## 4. Copy

`{credential}` follows the issue window: "email and API token" (Cloud), "personal access token" (Server PAT), "username and password" (Server basic). Section headers: "Jira site", "Sign-in", "Issues", "Updates". Field labels: "Site" (Cloud), "Jira URL" (Server), "Email", "API token", "Sign in with", "Username", "Token", "Password", "Find issues with" (segments "Filters", "JQL"), "Presets", "Assigned to" (value "You"), "Status", "Due", "Updated in the last 7 days", "Sort by", "Query", "Show up to … issues", "Check every". Filter choices and preset names are final in §2.3; the Due footnote is "Includes overdue issues.". Keychain note: "Saved in your Keychain. Sent only to {site}." (P14). Existing footnotes kept verbatim: "Generate an API Token in your Atlassian account settings." (link), "Generate a Personal Access Token in your Jira profile settings. Available on Jira Server 8.14+ and Data Center.", "Basic authentication using your Jira username and password. For older Jira Server instances.", "Use advanced search in Jira to create a JQL query and then paste it here." State copy is final in §3.

---

## 5. Accessibility plan

- E1 is the window's heading (`accessibilityHeading(.h1)`); section headers are headers.
- Every field has a visible label through `LabeledContent` or the form row; secure fields keep "API token", "Token" or "Password" labels (existing).
- Inline errors sit directly under their field and are also set as the field's accessibility hint (`A11Y-12`).
- A check result posts `AccessibilityNotification.Announcement` with the E1 sentence (`A11Y-08`).
- Tab order follows the visual order; E3 links are focusable and move focus to the target field; Esc closes the window (⌘W also).
- Query filters: the segmented picker is labelled "Find issues with"; "Presets" is a menu button whose items read "{preset}, selected" when checked; "Includes overdue issues." is the Due picker's accessibility hint while "Next 7 days" is chosen; E10 has the label "Query sent to Jira" with the query as its value. Changing a filter announces nothing (the result line changes only after a check). The replace alert is a standard alert, so VoiceOver reads its title and message and Esc cancels.
- Colour independence: every state has its symbol and sentence.
- Reduce Motion: no animation beyond system control transitions.
- Verification is blocked until rendered (specification only).

---

## 6. Architecture

| Layer | Type | Responsibility |
| --- | --- | --- |
| Domain (`Core/`) | `ConnectionStatus` | pure judgment from `SyncState` + last check result → state from §3 and ordered problem list with `SettingsField` targets |
| Domain | `SettingsField` | site, jiraURL, email, username, credential, query, limit; shared with `Route.settings(focus:)`. `query` focuses the query field on the JQL side and the "Find issues with" picker on the Filters side. |
| Domain | `ResultLimit` | parse and validate the `maxResults` string (whole number ≥ 1) |
| Domain | `QueryFilters` | `status`, `due`, `updatedRecently`, `sort` (§2.3); `jql` (the text it writes); `init?(parsing stored: String)` (the open rule in §2.3); `storedValue` (`""` for the defaults); `static let defaults`, whose `jql` equals `DefaultQuery.myOpenIssues` |
| Domain | `QueryPreset` | myOpenIssues, recentlyUpdated, dueInNext7Days, overdue → `QueryFilters`; `matching(_:)` for the menu checkmark |
| Presentation | `SettingsSummary` | E1, E2, E3 and inline copy for each state; unit-tested like `PopoverSummary` |
| App | `ConnectionChecker` | replaces `JiraTokenValidator`: closure-based `JiraClient.validateCredentials` (P11) then one search with `maxResults=1`; reports a `SyncFailure` or success with `total` when Server returns it |
| App | `SettingsView` + `StatusSection`, `SiteSection`, `SignInSection`, `IssuesSection`, `UpdatesSection` | `Form` with `.formStyle(.grouped)`; existing `@Default` and `@FromKeychain` bindings; existing `DebounceTextField` for site and URL |
| App | `AppDelegate.openSettingsWindow(focus:)` | today's `openPreferencesWindow` with the new title and a focus parameter |

No new Defaults or Keychain keys (OD-S1): the filters read and write the existing `jql` string, and which side the Issues section shows is view state (`@State`), never stored. Existing key names unchanged.

Unit tests (hostless, `Core/`): every one of the 60 combinations writes a distinct text and parses back to itself; `defaults.jql == DefaultQuery.myOpenIssues`; `""`, white space and the default text with extra spaces parse to the defaults; `defaults.storedValue == ""`; each preset matches its row in §2.3 (Recently updated per OD-Q2; Due in the next 7 days uses `duedate <= endOfDay("+7d")` per OD-Q3); a custom query (for example `project = ABC`) parses to nil.

---

## 7. Build placement

Phase 4 of the plan in `.considered/menu-bar-popover/DESIGN.md` §7. Until then the slice links to the existing Preferences window. A fixtures preview of every §3 state is part of phase 1 so both surfaces share `SyncFailure` copy.

## 8. Supersession ledger (owner's design versus this proposal)

| ID | Owner's current version | Proposal version | Recommendation |
| --- | --- | --- | --- |
| T-1 | Window title "Preferences"; menu item "Preferences..." | "JiraBar Settings"; "Settings…" | proposal (macOS naming) |
| T-2 | Centered `Form` with spacers | Grouped `Form` with four sections under a status block | proposal |
| T-3 | "Test" button with an icon-only valid or invalid result | "Check connection" with a text result and time, and the status block | proposal |
| T-4 | Labels with colons: "Org Name:", "API Token:", "Auth Type:", "JQL Query:", "Max Results:", "Refresh Rate:" | "Site", "API token", "Sign in with", "Query", "Show up to … issues", "Check every" | proposal |
| T-5 | JQL hint only | Hint kept on the JQL side, plus a result line and "Preview in Jira" on both sides | proposal |
| T-6 | Segmented "Jira Cloud" / "Self-Hosted / Server" | kept | unchanged |
| T-7 | Refresh options 1, 5, 10, 15, 30 minutes | kept | unchanged |
| T-8 | Debounced site fields; Keychain-backed secure fields | kept | unchanged |
| T-9 | Username field shown only for "Username & Password" | Also shown, as optional, for a Personal Access Token (same `jiraServerUsername` key), so "Needs you" works on a server that does not report the signed-in user | proposal (remedy for the account-not-confirmed state) |
| T-10 | One free-text "JQL Query:" field; since OD-Q7 its placeholder shows the default query | "Find issues with: Filters / JQL". Filters (Status, Due, Updated in the last 7 days, Sort by, Presets) lead; the JQL side keeps the field, its placeholder and the hint | owner decision (OD-Q1 to OD-Q3, OD-S1) |

## 9. Outcomes served

| Outcome | Statement | Measure | Signal | Acceptance check | Confidence |
| --- | --- | --- | --- | --- | --- |
| O3 | Minimize the likelihood of acting on out-of-date issue data without knowing its age | settings closes with a connected state | log `settings.check` result | When a token is rejected, the developer can paste a new one and see "Connected" before closing the window. (hypothesis) | hypothesis |

## 10. Limitations

- Specification only; visual and accessibility gates are blocked until rendered.
- Cloud search returns no total, so Cloud copy never shows a match count (A13).
- The filters' date boundaries are Jira's, not the Mac's local day (A25); "Unresolved" trusts the workflow's resolution (A26).
- The capped-set guidance line proposed in `menu-bar-popover` §8 Q9 ("Raise the limit, or sort your query by due date, …") is not part of this surface; it stays open there.
- The review packet (`REVIEW-PACKET.md`) is frozen for revision 4; the fresh critique has not run.
