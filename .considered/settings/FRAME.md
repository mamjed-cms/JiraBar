# Frame

**Surface id:** `settings`
**Route:** `frame x operate x flow`
**Delivery:** specification
**Target:** `JiraBar/Views/PreferencesView.swift`, `AppDelegate.openPreferencesWindow`; specification-only, no source change
**Status:** ready; built 2026-12-22 (owner override OD-Q15 below)
**Revision:** 7, 2026-12-22: the review of revision 6 (`REVIEW.r2.json`, stale; REVISE 94/140; F1 to F17) applied, F3 in the form the owner decided (OD-Q14); owner decisions OD-Q13, OD-Q14 and the shared visual language OD-V1 recorded below; the flow's Exit, Risk and Draft behavior revised; A14 and A38 revised. Changes are listed in `DESIGN.md` §12. Revision 6, 2026-12-22: the review of revision 5 (`REVIEW.r1.json`, stale; REVISE 101/140; F1 to F18) applied except F14, which the owner declined (OD-Q9); owner decisions OD-Q9 to OD-Q12 recorded below; A28, A32 and A37 resolved by them; A39 to A41 added. Changes are listed in `DESIGN.md` §12. Revision 5, 2026-12-22: choosing issues is always visual (owner decisions OD-Q1 to OD-Q8 and OD-S1 below, which replace revision 4's rows of the same ids). The Filters | JQL switch, the fixed "Assigned to: You" row and the Sort by filter are gone; facets, presets, saved filters and paste fill a builder, and raw JQL lives only under a collapsed "Advanced" disclosure.

## Job trace

**Record:** `hypothesis`
**Performer:** `J1`
**Job stage:** hire moment (setup), and Confirm when a sync problem sends the performer here
**Outcomes served:** `O3` (a connection that keeps data current, with its state visible); the rest is `not job-driven` (required to connect, `JOBS.md` scope ledger)
**jobs-score:** `6/12`
**Inherited assumptions:** `A1`, `A2` (`PRODUCT.md`), `A3` (`JOBS.md`)
**Anti-needs:** `X3` (credentials outside Keychain and the configured host), `X1` (noise)
**Arrival state (hypothesis):** At first launch, after the compact window says the token or query was rejected, or when the list shows the wrong issues, the developer opens Settings with their Jira site address and a token from their Atlassian or Jira profile at hand, and sometimes a Jira search they already use.
**Exit state:** so I can close Settings knowing JiraBar is syncing the right issues.
**Mode from job record:** hire (setup) would suggest `persuade`; overridden to `operate` because the performer already chose the client (`E6`) and the finish is a completed configuration, not a commitment.
**Break-stage P0 question:** the main job's break stage (Locate) is not on this surface. Its Confirm break (`E5`, trusting the data) is: Q1 asks whether JiraBar is syncing.

## Brief score

| # | Dimension | 0 | 1 | 2 | Score | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| PS1 | Human named | "users" | a role | a role with expertise level and context of use | 1 | J1 (hypothesis cap) |
| PS2 | Decision named | none | implied | explicit decision with a time budget | 2 | decision below; minutes at setup |
| PS3 | Consequence named | none | vague | specific cost of being wrong | 2 | empty or wrong list; a query the person had to write; X3 |
| PS4 | Frequency named | none | approximate | specific cadence and trigger | 1 | first launch, token rejection, wrong list (hypothesis cap) |
| PS5 | Success measurable | none | subjective | observable behavior change or metric | 1 | O3 measure (hypothesis cap) |
| PS6 | Scope bounded | open ended | loosely bounded | explicit in and out of scope | 2 | the P10 settings; the owner's facet, preset, saved-filter and paste list (OD-Q2 to OD-Q5); a live match count declined |
| PS7 | Constraints known | none | some | data, platform, performance, compliance, brand | 2 | Keychain only, Defaults keys fixed (OD-S1), Jira API facts P21 to P27, HIG settings window rules |
| PS8 | Current state known | none | anecdotal | existing behavior, workaround, or prior art documented | 2 | `PRODUCT.md` P10, P11, P13, P14 from source; `DefaultQuery` |

**Total:** 13 / 16
**Gate:** proceed

## Decision

> The developer decides whether JiraBar is connected to the right Jira site, with a credential Jira accepts, and shows the issues they mean, chosen by picking rather than writing a query, within a few minutes at setup or when a sync problem sends them here; being wrong costs an empty or wrong list, or a token pasted where it should not go.

**Human goal:** complete
**Observable finish:** the status block at the top reads connected, with a recent update time (and the issue count once a sync has run the stored query); the Issues section names what it shows ("My open issues", a saved filter, or the picked filters) and Jira accepted it; the window closes.
**Current workaround or alternative artifact considered:** the current Preferences window (P10): Cloud or Server picker, fields, a free-text "JQL Query:" field with the hint "Use advanced search in Jira to create a JQL query and then paste it here.", and a Test button whose result is an icon.

## Mode and surface choice

**Mode:** operate
**Mode evidence:** a settings task with a completed configuration as the finish (`forms.md`).
**Surface route:** flow
**Why this is one surface:** every field feeds one result, a working sync of the intended issues; the status block judges that result.
**Mode collision rejected or split:** About stays a separate window (deferred, unchanged). No account switching. Jira's own search stays in Jira ("Edit in Jira"); JiraBar does not embed a query editor beyond the Advanced field.
**Dashboard type:** not a dashboard

## Flow facts

| Need | Capture |
| --- | --- |
| Entry | First launch (the compact window's unconfigured state offers "Open Settings"); a sync problem line with an "Open Settings" button that opens Settings with the failing field focused; ⌘, or the gear in the compact window; the status item's secondary-click menu. Resumes with every saved value. |
| Primary job | a connection Jira accepts, returning the intended issues |
| Steps | one pane, four sections in dependency order: Jira site → Sign-in → Issues (the builder, then the ways in from Jira, then the limit) → Refresh. Each section validates its own fields; the status block judges the whole. |
| Exit | close the window (⌘W or the close button; Esc never closes it, OD-Q14). Closing discards any site, Jira URL or Advanced edit not yet saved by Return or by leaving its field (OD-Q15), then reschedules the refresh timer and refreshes (P2) with the saved values, including a saved site no check has succeeded with (OD-Q14). Every other value was saved as it changed. |
| Risk | privacy: the token, a pasted link to another site (nothing is sent to it, P14), and a site address committed half-typed. A half-typed address is never saved by a close: the site fields save on Return, on leaving the field (OD-Q15) or on "Check connection", closing discards an unsaved edit (the window marks itself closing before editing ends), and every refresh reads saved values only. While Settings is open, no automatic request goes to a changed site or credential until "Check connection" or a sync has succeeded with it; closing Settings refreshes the saved site, by owner decision (OD-Q14). Replacing a query removes conditions; it applies with a receipt that names what it replaced, and "Put back query" stays until the window closes. No other destructive action exists. |
| Draft behavior | the site and Jira URL fields, and the Advanced JQL field, edit a draft that saves when Return is pressed or the person leaves the field (Tab, or a click on another control; OD-Q15), the site fields also when "Check connection" is pressed, and is discarded when the window closes; while the field has focus with a change it shows "Not saved yet. Press Return or leave the field to save it."; the other text fields autosave as typed (existing `DebounceTextField`); secrets written to the Keychain on change (existing `@FromKeychain`); every facet, preset, saved-filter or paste change writes the existing `jql` key at once, `""` for the default (OD-S1). No Save button, matching macOS settings windows. |

## Question inventory

| ID | Tier | Question | Decision it drives | Frequency | Default or disclosed | Outcome |
| --- | --- | --- | --- | --- | --- | --- |
| Q1 | P0 | Is JiraBar connected and syncing my issues? | close Settings, or fix something | every open | default | O3 |
| Q2 | P1 | Which Jira site am I connecting to? | enter or correct the site | setup | default | not job-driven: required to connect |
| Q3 | P1 | Does Jira accept my sign-in, and where is it kept? | paste a new token, or trust the stored one | setup, token expiry | default | constraint (security) |
| Q4 | P1 | Which issues will it show? | pick a starting point, then adjust the filters | setup, occasional | default | O3 |
| Q5 | P2 | What do I fix when it isn't working? | go to the failing field | on failure | default when failing | O3 |
| Q6 | P2 | How often does it check Jira? | change the interval | rare | default | O5 |
| Q7 | P2 | How many issues does it show? | change the limit | rare | default | O3 |
| Q8 | P3 | Where do I get a token? | open the token page | first setup | default footnote | not job-driven: setup help |
| Q9 | P2 | Does Jira accept the issues I picked? | keep the choice, or change the condition Jira names | after each change | default, after a change | O3 |
| Q10 | P3 | Can I use a search I already have in Jira? | pick a saved filter, or paste its link | setup, occasional | saved filters in the starting-point menu; paste in the Issues section, after the filters | not job-driven: owner decision (OD-Q4, OD-Q5) |
| Q11 | P3 | What exactly does JiraBar ask Jira for? | read or edit the query by hand | rare | disclosed (collapsed "Advanced") | not job-driven: owner decision (OD-Q6) |

## Object model

| Object | Identity | Ranked attributes | States | Relationships | Actions |
| --- | --- | --- | --- | --- | --- |
| Connection | the site (`<org>.atlassian.net` or the Server URL) | instance type; credential state; last successful sync; issue count | not set up, not checked yet, checking, connected, sign-in rejected, site unreachable, site invalid, query rejected, rate limited, stale | uses one credential and one query | check connection |
| Credential | the account (email or username) | auth type (Cloud token, Server PAT, Server password); stored in Keychain | empty, saved, rejected | belongs to a connection | replace (paste), get a token (Cloud) |
| Query | the stored `jql` text; empty means "My open issues" (OD-Q7) | how it reads as filters; the starting point it matches; whether Jira accepted it | default; a preset; a saved filter; filters; partly filters (conditions the filters cannot show are kept and listed); Advanced only (cannot be shown as filters); needs a filter (nothing restricts it); checking; accepted; rejected by Jira (with Jira's message) | runs on the connection; read and written by pure `Core/` logic (OD-S1) | start from a preset or saved filter, change a facet, paste a link or query, put back the query from before a replacement, edit in Jira, edit by hand under Advanced |
| Facet catalogue | the site | projects, issue types, priorities, starred filters, each loaded from Jira | not available yet (no site or sign-in), waiting for a check (site or sign-in changed), loading, loaded, failed, can't reach the site, rate limited, offline, needs sign-in, empty, long (searchable) | belongs to the connection; lives for the window's lifetime only (P12) | search, retry |
| Search link | the pasted text | host; `jql` or `filter` parameter; raw JQL | fills the filters, fills them partly, used as written, another site's link, not a Jira link or query | targets the query; never fetched | paste, use its query (another site's `jql` link only) |
| Schedule | refresh interval | minutes | one of 1, 5, 10, 15, 30 | drives the timer | change |

## Where the evidence disagrees

`JOBS.md` names no split that touches this surface.

## Candidate elements and deletions

| Element | Answers question | Keep, disclose, or delete | Reason |
| --- | --- | --- | --- |
| Status block (connection judgment, last update, fix links) | Q1, Q5 | keep | the flow's P0; replaces the icon-only Test result |
| Site fields (Cloud/Server picker; org or URL) | Q2 | keep | existing fields and labels |
| Sign-in fields and "Check connection" | Q3 | keep | existing fields; Test renamed to its outcome |
| Keychain note | Q3 | keep | answers F4 with a source fact (P14) |
| "Start from" menu: the four presets and the starred saved filters | Q4, Q10 | keep (new) | OD-Q3, OD-Q4: one choice fills the builder |
| Assigned to and Status | Q4 | keep (new) | OD-Q2; the two facets every preset sets |
| Projects, Issue types, Priority (multi-select, loaded from Jira) | Q4 | keep (new) | OD-Q2; projects searchable for long lists |
| Due, Watching, Reported by me, Updated in the last 7 days | Q4 | keep (new) | OD-Q2, OD-Q8; visible by default (OD-Q9) |
| "More filters" disclosure over Issue types, Priority, Due and the three switches | Q4 | delete (declined) | owner declined it (OD-Q9); density is handled by grouping and spacing |
| Query receipt: Jira's check, the saved-filter row, conditions the filters cannot show, the needs-a-filter notice | Q9, Q4 | keep (new) | OD-Q6 (never dropped silently); Jira's validation error on save (owner) |
| Paste a Jira link or query | Q10 | keep (new) | OD-Q5 |
| Edit in Jira | Q10 | keep (new, replaces "Preview in Jira") | OD-Q5 |
| Advanced (editable JQL), collapsed | Q11 | disclose | OD-Q6: never a peer mode, never the default path |
| Issue limit | Q7 | keep | existing `maxResults`, validated |
| Refresh interval | Q6 | keep | existing values |
| Token help link | Q8 | keep | existing footnote link (Cloud) |
| Centered form with spacers | layout | replace | grouped form, the system settings layout |
| Icon-only Test result | Q3 | replace | text result with time |
| Window title "Preferences" | chrome | replace | "JiraBar Settings" (macOS naming) |
| "Query missing" as a setup problem | Q1, Q5 | delete | an empty query runs "My open issues" (OD-Q7) |
| "Find issues with: Filters / JQL" switch | Q4 | delete | OD-Q6: raw JQL is never a peer mode |
| Fixed "Assigned to: You" row | Q4 | delete | OD-Q2: Assigned to is a facet (Me, Unassigned, Anyone) |
| Sort by filter | Q4 | delete | not among the owner's facets; the builder sorts newest updated first (OD-Q11) |
| Live "N issues match" count, and the match count in the check result | Q4 | delete | owner declined a live count |
| "Replace your JQL query?" alert | Q4 | delete | replacements apply with a receipt that names what it replaced, and "Put back query" |

## Owner decisions, 2026-12-22

Source: owner decision interview, 2026-12-22, `elicited (owner)`, relayed by the coordinator. These are product decisions, recorded as constraints for this surface. They replace the rows with the same ids in revision 4 (an earlier interview the same day): that revision's OD-Q1 ("Unresolved" default) now sits in OD-Q2, its OD-Q2 (the Updated switch and the "Recently updated" preset) in OD-Q2 and OD-Q3, and its OD-Q3 ("Next 7 days" includes overdue) in OD-Q8. OD-Q7 was decided earlier the same day and is already built (`DefaultQuery`, commits `48bdedf` and `4ffc5be`).

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q1 | Asking users to write a query string is a failure. Choosing which issues JiraBar shows must always be visual, and typing JQL is never required. | `DESIGN.md` §2.3 to §2.5: every query is reachable through presets, saved filters, facets or paste; Advanced is optional |
| OD-Q2 | Visual builder facets: Assigned to (Me, Unassigned, Anyone); Status (Unresolved, the default, To do, In progress, Done: Jira status categories); Projects (multi-select, loaded from Jira, searchable for long lists); Issue types (multi-select, loaded); Priority (multi-select, loaded); Due (Overdue, Next 7 days, Any); Watching; Reported by me; Updated in the last 7 days (a switch). JiraBar generates the JQL behind the scenes. | `DESIGN.md` §2.3 facet table, §2.4 lists; "Any status" added because OD-Q3 needs it |
| OD-Q3 | Presets are pre-filled builder states: My open issues (the default; generates exactly `DefaultQuery.myOpenIssues` = `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC`), Reported by me, Watching, Recently updated (assigned to me, any status, updated in the last 7 days, newest first). Any status therefore needs representing. | `DESIGN.md` §2.3 presets; A32 for the two presets whose status and assignee the decision does not state |
| OD-Q4 | A saved-filter picker lists the user's favourite Jira filters (`/filter/favourite`, P25) and uses `filter = <id>`. | `DESIGN.md` §2.3 "Start from", §2.4 saved-filter row |
| OD-Q5 | Pasting a Jira search or filter URL, or raw JQL, fills the builder where it maps. "Edit in Jira" opens the current query in Jira's own search. | `DESIGN.md` §2.5; A33 |
| OD-Q6 | Editable raw JQL exists only under a collapsed "Advanced" disclosure, never as a peer mode and never as the default path. A query that can't be shown as facets is stated plainly and opened in Advanced. Conditions are never dropped silently. | `DESIGN.md` §2.5 Advanced, §3 query readings, §6 round trip |
| OD-Q7 | An empty stored query = My open issues, and is not "not set up". | `DESIGN.md` §2.3, §3 ("Not set up" names only the site and the sign-in). Supersedes the `PRODUCT.md` Data constraint "JQL default is empty (unconfigured)", now corrected there. |
| OD-Q8 | "Next 7 days" includes overdue (`duedate <= endOfDay("+7d")`). Overdue is also its own choice. | `DESIGN.md` §2.3 Due, with the footnote "Includes overdue issues."; A25, A29 |
| OD-S1 | No new Defaults key and nothing encoded in `jql`. The builder state is derived from the stored `jql` by pure `Core/` parse and generate logic. The default builder state writes `""`. | `DESIGN.md` §2.6 storage rules, §6; `AGENTS.md` storage rules unchanged |
| (owner) | A live "N issues match" count is declined. Jira's validation error is still shown when saving. | `DESIGN.md` §2.6 save check, §3; A13 (revised), A36 |

OD-Q9 to OD-Q12: owner decisions, 2026-12-22, `elicited (owner)`, relayed by the coordinator after the review of revision 5 (`REVIEW.r1.json`). OD-Q9 answers that review's F14; OD-Q10 to OD-Q12 settle the open questions A32, A37 and A28 (revision 5 `DESIGN.md` §11).

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q9 | All nine facets stay visible in the default view (OD-Q2). Review F14 (keep Start from, Assigned to, Status and Projects visible; put Issue types, Priority, Due and the three switches under a "More filters" disclosure with an active count) is declined. The density concern is handled by grouping and spacing only. | `DESIGN.md` §2.2: the facets sit in three system section groups of 3, 3 and 4 rows; ledger T-11 records the declined alternative |
| OD-Q10 | The "Reported by me" and "Watching" presets show unresolved issues assigned to anyone. | `DESIGN.md` §2.3 presets (unchanged values); A32 resolved |
| OD-Q11 | No sort control. The builder always sorts by `updated DESC`, and any other `ORDER BY` found in a pasted or stored query is kept as written. | `DESIGN.md` §2.3 Sort row, §6.1 reader; A37 resolved |
| OD-Q12 | A query with no restriction is refused on Data Center and Server too, the same as Cloud. The builder asks for at least one filter. | `DESIGN.md` §2.3, §2.5 Advanced, §2.6, §3.2 "Needs a filter"; A28 resolved |

OD-Q13, OD-Q14 and OD-V1: owner decisions, 2026-12-22, `elicited (owner)`, relayed by the coordinator after the review of revision 6 (`REVIEW.r2.json`). OD-Q13 and OD-Q14 settle revision 6's two open questions (`DESIGN.md` §11); OD-Q14 decides how that review's F3 is applied. OD-V1 is the visual language the owner chose for `menu-bar-popover` the same day; Settings must match it while staying a native settings window.

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q13 | After a query change there is no immediate refresh. The change applies at the next scheduled refresh, as specified. | `DESIGN.md` §2.6 "A sync finishes", §3.1 E2 lead (b) "Your changes apply at the next refresh"; SS-01 |
| OD-Q14 | Closing Settings still refreshes a deliberately saved site when it changed, even without "Check connection". The close refresh is not gated on a checked connection; the half-typed-host leak (review F3) is fixed at its source instead: no Esc-to-close (Settings closes with ⌘W or the close button, as standard); an edit not committed with Return is discarded on close, not saved; a refresh only ever uses committed values. | `DESIGN.md` §2.1, §2.2 E4, E10.3, §2.5, §2.6 "Settings closes", §5, §6 `SettingsDraft`, AT-04, AT-05; flow facts Exit, Risk, Draft behavior above |
| OD-V1 | Shared visual language, "Things-style calm" (owner-chosen for the issue window): calm and quiet, one clear anchor per view, generous whitespace instead of boxes, outlines or nested cards; section headers in sentence case, a bold title with an optional faint count, no all caps and no decorative icons; one-line rows wherever possible, secondary information in `.secondary` and only where it adds meaning; red only for errors and overdue; native controls and system materials only, no custom glass, no opaque custom backgrounds, no Things branding; shared copy terms with the issue window ("Updated {age}" for freshness, "Refresh" for the sync action, "Open in Jira"), one term each for refresh, check and update on both surfaces. The nine visible facets (OD-Q9) and the Advanced-only JQL (OD-Q6) stay. | `DESIGN.md` §2.7 (rules and terms), §2.2, §3, §4; `PRODUCT.md` Shared visual language; cross-surface notes in `DESIGN.md` §12 |

OD-Q15: owner override, 2026-12-22, `elicited (owner)`, relayed by the coordinator with the build order. It answers revision 7's open question (`DESIGN.md` §11) against the recommendation there.

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q15 | The site, Jira URL and Advanced fields save when the person leaves the field (Tab or click away) as well as on Return. Closing the window must still discard an unsaved edit: an `NSWindowDelegate` `windowShouldClose` marks the window as closing before the field ends editing, so the end of editing on close never commits. AT-04 (a half-typed host is never saved by a close) must pass, plus a test for save-on-leave. | `DESIGN.md` §2.2 E4, E10.3, §2.5, §2.6, §3.1 "Not saved yet", §4, §5, §6 `SettingsDraft`, AT-03 (revised), AT-06 (new), §11, §12 revision 8; A42 revised; flow facts Exit, Risk, Draft behavior above. "Not saved. Press Return to save it." becomes "Not saved yet. Press Return or leave the field to save it.", shown while the field has focus with a change |

## Assumptions

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A1 | Inherited from `PRODUCT.md`. | — | RQ2 |
| A13 | (revised, revision 5) "Check connection" runs the existing credential probe (P11) and then one search with the current query and `maxResults=1`. It reports whether the site, the sign-in and the query work, never how many issues match (owner declined a count). The issue count in the status block is the last sync's (P3). | — | Fixture capture, phase 1 |
| A14 | (revised, revision 7) The issue limit accepts whole numbers of 1 or more; no upper bound is enforced or stated. Jira may return fewer issues than the limit asks for (Cloud `search/jql`: fewer per page when many fields are requested, at most 5000), so the capped notice tells the two causes apart: "Raise the limit to see more." only when the number returned equals the limit, otherwise "Jira sent only {n}. Narrow the filters to see the rest." | A person who sets a very high limit is told that Jira, not the limit, stopped the list. | Desk: Jira docs per instance type; SS-11 |
| A15 | Opening Settings from a sync problem focuses the failing field (token, site, or the Issues section). | — | Slice check |
| A16 | The window stays AppKit-hosted (`NSWindow` + `NSHostingController`) instead of a SwiftUI `Settings` scene, so the existing reuse logic and the AppKit secondary-click menu keep working without moving to a SwiftUI `App` lifecycle. | A later lifecycle move can swap in `Settings`/`SettingsLink` without changing the view. | Decision record in `DESIGN.md` |
| A24 | Retired in revision 5: the fixed "Assigned to: You" row is replaced by the Assigned to facet (OD-Q2). | — | — |
| A25 | Jira evaluates `startOfDay()`, `endOfDay("+7d")` and relative dates on its side, in the time zone of the Jira profile or server (P27 names "your configured time zone (which is by default the Jira server's time zone)" for `updated`). The issue window labels due dates by the Mac's local day. Near midnight, "Overdue" and "Next 7 days" can include or miss an issue by one day compared with the issue window's labels. | Copy never promises a local-day boundary for the filters. | Fixture capture with the Mac and the Jira profile in different time zones |
| A26 | "Unresolved" (`resolution = Unresolved`) relies on the workflow setting a resolution when work is done. An issue moved to a done status without a resolution still matches "Unresolved"; in a service team-managed space, which has no resolution field (P24), "Unresolved" cannot work and Jira's check names the problem. | Such issues stay listed until the workflow sets a resolution. | Desk: run both queries on the owner's site and compare counts |
| A27 | Retired in revision 5: there is no Filters or JQL side to derive (OD-Q6). | — | — |
| A28 | (owner-confirmed, OD-Q12) The builder never writes a query with no restriction, and a query typed under Advanced with no condition is not saved, on Cloud and on Server/Data Center alike. Cloud rejects one (P26); on Server it would list the first issues of every project the account can see. | A person who wants a wide list adds any one filter (one project, for example). | Confirmed by the owner, 2026-12-22 |
| A29 | JQL field names, keywords and function names are case-insensitive, so `duedate` (as OD-Q8 writes it) is accepted although the references name the field `due` with the alias `dueDate` (P27). The reader compares them case-insensitively. | If wrong, Jira's check rejects the Due facet's clause at once and names it. | The save check on a Cloud and a Server fixture, phase 1 |
| A30 | Cloud still accepts `project` in JQL, though its reference now documents the field as `space` (P27). The builder writes `project`; the reader accepts both. Copy says "Projects", the owner's word (OD-Q2). | If wrong, Jira's check rejects the Projects clause on Cloud and names it. | Save check on a Cloud fixture, phase 1 |
| A31 | Inside a double-quoted JQL value, a backslash escapes `"` and `\`. The builder quotes every list value. | A project, type or priority name with a quote mark could be rejected; Jira's check names it. | Unit test plus a fixture with a quoted name |
| A32 | (owner-confirmed, OD-Q10) The "Reported by me" and "Watching" presets set Assigned to: Anyone, keep Status at its default (Unresolved), and turn on their own switch. | A person who expects done issues in those lists switches Status to "Any status". | Confirmed by the owner, 2026-12-22 |
| A33 | Jira search links carry their query in a `jql` parameter (or `jqlQuery` on older Server navigator links) and a saved filter in a `filter` parameter with a positive whole-number id. `/issues/?filter=<id>` is documented (P25 `viewUrl`) and `/issues?jql=` is the route JiraBar already opens (P8); board, browse and older navigator paths are assumed to use the same parameters. JiraBar reads a pasted link locally and never fetches it. | A link form with neither parameter reads as "not a Jira link or query", and nothing changes. | Fixture links from the owner's site, phase 1 |
| A34 | Issue types and priorities are listed once per name (Cloud lists a team-managed project's own types separately, P22) and written to JQL by name, so one name matches that type in every project. | Two different types sharing a name cannot be told apart; both match. | Fixture capture on a Cloud site with team-managed projects |
| A35 | Cloud project lists load the first 100 projects by name (`orderBy=name`) and search the rest with `query` as the person types (P21); Server loads the whole list from `/rest/api/2/project` once and filters it locally. | A Server with thousands of projects returns one large response; the list still filters locally. | Fixture capture on a large site |
| A36 | The save check is one search with the saved query and `maxResults=1`, one second after the last change. It reports only that Jira accepted the query, or Jira's own messages; it never shows a count. | One extra request per settled change while Settings is open. | Fixture capture, phase 1 |
| A37 | (owner-confirmed, OD-Q11) The builder always sorts newest updated first (`ORDER BY updated DESC`) and offers no sort control. A stored or pasted query with another sort keeps that sort as written and lists it with the conditions the filters cannot show; a query with no `ORDER BY` reads as the builder's sort and gains `ORDER BY updated DESC` at its next change. | A person who wants a due-date sort types it under Advanced; it is then kept. | Confirmed by the owner, 2026-12-22 |
| A38 | (revised, revision 7) Jira's validation messages are shown as Jira words them, every one, one per line (above five, "and {n} more" expands the rest in place; none is hover-only). They may use Jira's vocabulary ("work item", "space") instead of JiraBar's. | Two vocabularies in one window. | Fixture capture of a rejected query on Cloud and Server |
| A39 | Cloud accepts the Data Center status category names in JQL: `statusCategory = "To Do"` and `statusCategory = "In Progress"` (P24 documents them for Data Center only). The Cloud JQL fields reference has no status-category entry and names only `statusCategory = Done`; Cloud's `GET /rest/api/3/statuscategory` example lists a category named "In Progress", which supports the spelling but does not document it for JQL. | If wrong, Jira's check rejects the "To do" or "In progress" clause on Cloud at once and names it; the fix is to write the names `/statuscategory` returns (P24) instead of fixed strings. | Save check on a Cloud fixture for each Status choice, phase 1 |
| A40 | On macOS the system Paste button calls its handler only when the clipboard holds at least one string (Apple: the handler is called "with at least one item of the specified `Transferable` type"), so a click with no text on the clipboard reaches JiraBar as nothing. A handler call whose strings are all empty or white space does reach it. | A click with no text shows no receipt; the row's footnote, always visible, says what to copy. | Fixture check in phase 1: click Paste with an empty clipboard, an image on the clipboard, and white space only |
| A41 | `Retry-After` (P28) is read as whole seconds. When a 429 carries no usable value, JiraBar waits 60 seconds. | A different unit would retry too early or too late; the copy shows the computed time, so the person sees when. | Fixture capture of a 429 on Cloud; Data Center with rate limiting on, phase 6 |
| A42 | (revised, OD-Q15) Closing an `NSWindow` ends editing in its text fields, and SwiftUI reports that as focus leaving the field, so a field that saves on focus loss would save on close unless the close is known first. `NSWindowDelegate.windowShouldClose(_:)` runs for ⌘W and the close button before the window closes and ends editing, so Settings marks itself closing there and every later end of editing saves nothing. A click on the close button does not take first responder, so it does not end editing before `windowShouldClose`. | If AppKit ever ended editing before `windowShouldClose`, a half-typed host would be saved by a close; AT-04 tests the ordering the window relies on. | Fixture check in phase 1: type into the Jira URL, press ⌘W, reopen, and confirm the saved value and that no request reached the typed host (AT-04) |

## Blocking facts

None. The owner decided the facets, presets, saved filters, paste, Advanced, the default and storage (OD-Q1 to OD-Q8, OD-S1) on 2026-12-22, and the facet visibility, preset scope, sort and the unrestricted-query rule (OD-Q9 to OD-Q12) the same day, and the refresh after a query change, the close refresh and the shared visual language (OD-Q13, OD-Q14, OD-V1) after the review of revision 6; A28, A32 and A37 are now owner-confirmed. The nonblocking gaps A39 to A42 are carried as assumptions with fixture checks. Two nonblocking questions remain for the owner (`DESIGN.md` §11), each with a recommended answer the specification already follows.

## Frame exit

- [x] The brief is scored, and the total is 8 or above or the acceptance is recorded.
- [x] One decision and one mode are declared.
- [x] Dashboard type is declared, or the surface is not a dashboard.
- [x] Q1 has a decision and a P0 candidate.
- [x] Every kept element has a question tag.
- [x] Mode collision is split or rejected.
- [x] All nonblocking gaps are labeled assumptions.
- [x] No unresolved blocking fact affects the next command.
