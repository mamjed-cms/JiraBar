# Design: settings window

**Surface id:** `settings`
**Status:** draft (specification only)
**Review status:** pending fresh critique (no review packet frozen for this surface yet; `menu-bar-popover` is reviewed first)
**Updated:** 2026-12-22 (aligned with `menu-bar-popover` revision 3: Help destination (OD10), the account-not-confirmed state and its remedy, an optional username for a Server token, offline recovery copy (OD8). Earlier, revision 2: placeholder Server host counts as missing, one "Open Settings" label for issue-window remedies, credential naming, Help placement)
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
| State inventory | not set up, not checked yet, checking, connected, sign-in rejected, access refused (Server), site unreachable, site invalid, offline, query empty, query rejected, query returns no issues, capped, limit invalid, Keychain write failed, Jira server error, account not confirmed. Matrix in §3. |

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
│  Query  [ assignee = currentUser() AND statusCategory    ]│  E7 P1 (monospaced, 3–5 lines)
│         [ != Done ORDER BY duedate                       ]│
│  Returns 23 issues · JiraBar shows the first 10.  Preview in Jira ›
│  Use advanced search in Jira to create a JQL query and then paste it here.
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
| E7 | `TextField(axis: .vertical)`, `lineLimit(3...5)`, `.body.monospaced()`. Result line under it after a check; "Preview in Jira" link trailing. Existing hint kept below. |
| E8 | Integer field, 60 pt wide, between "Show up to" and "issues"; footnote states the consequence (`CONT-06`). Stored to the existing `maxResults` string key; invalid input is not saved. |
| E9 | Picker "Check every" with the existing values 1, 5, 10, 15, 30 minutes. |

Spacing uses the grouped form's system metrics; no custom paddings beyond the 4 / 8 / 12 / 16 pt tokens shared with the issue window.

---

## 3. State matrix

| State | Trigger | E1 status block | Inline (beside the field) | A1 Check connection |
| --- | --- | --- | --- | --- |
| Not set up | site, credential or query missing; on Server the placeholder default `https://jira.example.com` counts as a missing site (the same rule as the issue window) | `circle.dashed` "Not connected yet" / "Add {missing parts} below." / E3 links per missing part | none until the field is left empty after editing | enabled; on press names the empty fields |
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
| Query empty | JQL is "" | part of "Not set up" | "Add a query to choose which issues appear." | enabled |
| Query rejected | 400 with `errorMessages` (P16) | "Jira couldn't run your query" / E3 "Edit query" | under the query: Jira's first error message | enabled |
| Query returns none | search succeeds with 0 issues | "Connected to {site}" / "Your query returns no issues" | result line "Returns no issues" | enabled |
| Capped | more match than the limit | "Connected to {site}" / "{n} issues · updated {age}" | Server: "Returns 23 issues · JiraBar shows the first 10." Cloud: "Returns more issues than JiraBar shows (10)." | enabled |
| Limit invalid | not a whole number of 1 or more (A14) | unchanged | "Enter a whole number of 1 or more." (last valid value stays saved) | enabled |
| Keychain write failed | `CachedSecret.set` returns false | unchanged | under the token field: "Couldn't save the {credential} to your Keychain. Try again." | enabled |
| Jira server error | 5xx | "Jira returned an error ({code})" | result line with time | enabled |

---

## 4. Copy

`{credential}` follows the issue window: "email and API token" (Cloud), "personal access token" (Server PAT), "username and password" (Server basic). Section headers: "Jira site", "Sign-in", "Issues", "Updates". Field labels: "Site" (Cloud), "Jira URL" (Server), "Email", "API token", "Sign in with", "Username", "Token", "Password", "Query", "Show up to … issues", "Check every". Keychain note: "Saved in your Keychain. Sent only to {site}." (P14). Existing footnotes kept verbatim: "Generate an API Token in your Atlassian account settings." (link), "Generate a Personal Access Token in your Jira profile settings. Available on Jira Server 8.14+ and Data Center.", "Basic authentication using your Jira username and password. For older Jira Server instances.", "Use advanced search in Jira to create a JQL query and then paste it here." State copy is final in §3.

---

## 5. Accessibility plan

- E1 is the window's heading (`accessibilityHeading(.h1)`); section headers are headers.
- Every field has a visible label through `LabeledContent` or the form row; secure fields keep "API token", "Token" or "Password" labels (existing).
- Inline errors sit directly under their field and are also set as the field's accessibility hint (`A11Y-12`).
- A check result posts `AccessibilityNotification.Announcement` with the E1 sentence (`A11Y-08`).
- Tab order follows the visual order; E3 links are focusable and move focus to the target field; Esc closes the window (⌘W also).
- Colour independence: every state has its symbol and sentence.
- Reduce Motion: no animation beyond system control transitions.
- Verification is blocked until rendered (specification only).

---

## 6. Architecture

| Layer | Type | Responsibility |
| --- | --- | --- |
| Domain (`Core/`) | `ConnectionStatus` | pure judgment from `SyncState` + last check result → state from §3 and ordered problem list with `SettingsField` targets |
| Domain | `SettingsField` | site, jiraURL, email, username, credential, query, limit; shared with `Route.settings(focus:)` |
| Domain | `ResultLimit` | parse and validate the `maxResults` string (whole number ≥ 1) |
| Presentation | `SettingsSummary` | E1, E2, E3 and inline copy for each state; unit-tested like `PopoverSummary` |
| App | `ConnectionChecker` | replaces `JiraTokenValidator`: closure-based `JiraClient.validateCredentials` (P11) then one search with `maxResults=1`; reports a `SyncFailure` or success with `total` when Server returns it |
| App | `SettingsView` + `StatusSection`, `SiteSection`, `SignInSection`, `IssuesSection`, `UpdatesSection` | `Form` with `.formStyle(.grouped)`; existing `@Default` and `@FromKeychain` bindings; existing `DebounceTextField` for site and URL |
| App | `AppDelegate.openSettingsWindow(focus:)` | today's `openPreferencesWindow` with the new title and a focus parameter |

No new Defaults or Keychain keys. Existing key names unchanged.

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
| T-5 | JQL hint only | Hint kept, plus a result line and "Preview in Jira" | proposal |
| T-6 | Segmented "Jira Cloud" / "Self-Hosted / Server" | kept | unchanged |
| T-7 | Refresh options 1, 5, 10, 15, 30 minutes | kept | unchanged |
| T-8 | Debounced site fields; Keychain-backed secure fields | kept | unchanged |
| T-9 | Username field shown only for "Username & Password" | Also shown, as optional, for a Personal Access Token (same `jiraServerUsername` key), so "Needs you" works on a server that does not report the signed-in user | proposal (remedy for the account-not-confirmed state) |

## 9. Outcomes served

| Outcome | Statement | Measure | Signal | Acceptance check | Confidence |
| --- | --- | --- | --- | --- | --- |
| O3 | Minimize the likelihood of acting on out-of-date issue data without knowing its age | settings closes with a connected state | log `settings.check` result | When a token is rejected, the developer can paste a new one and see "Connected" before closing the window. (hypothesis) | hypothesis |

## 10. Limitations

- Specification only; visual and accessibility gates are blocked until rendered.
- Cloud search returns no total, so Cloud copy never shows a match count (A13).
- No review packet is frozen for this surface in this pass.
