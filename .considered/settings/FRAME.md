# Frame

**Surface id:** `settings`
**Route:** `frame x operate x flow`
**Delivery:** specification
**Target:** `JiraBar/Views/PreferencesView.swift`, `AppDelegate.openPreferencesWindow`; specification-only, no source change
**Status:** ready
**Revision:** 4, 2026-12-22: query filters and presets (OD-Q1 to OD-Q3), the empty query runs "My open issues" (OD-Q7), no new storage (OD-S1)

## Job trace

**Record:** `hypothesis`
**Performer:** `J1`
**Job stage:** hire moment (setup), and Confirm when a sync problem sends the performer here
**Outcomes served:** `O3` (a connection that keeps data current, with its state visible); the rest is `not job-driven` (required to connect, `JOBS.md` scope ledger)
**jobs-score:** `6/12`
**Inherited assumptions:** `A1`, `A2` (`PRODUCT.md`), `A3` (`JOBS.md`)
**Anti-needs:** `X3` (credentials outside Keychain and the configured host), `X1` (noise)
**Arrival state (hypothesis):** At first launch, or after the compact window says the token or query was rejected, the developer opens Settings with their Jira site address and a token from their Atlassian or Jira profile at hand.
**Exit state:** so I can close Settings knowing JiraBar is syncing the right issues.
**Mode from job record:** hire (setup) would suggest `persuade`; overridden to `operate` because the performer already chose the client (`E6`) and the finish is a completed configuration, not a commitment.
**Break-stage P0 question:** the main job's break stage (Locate) is not on this surface. Its Confirm break (`E5`, trusting the data) is: Q1 asks whether JiraBar is syncing.

## Brief score

| # | Dimension | 0 | 1 | 2 | Score | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| PS1 | Human named | "users" | a role | a role with expertise level and context of use | 1 | J1 (hypothesis cap) |
| PS2 | Decision named | none | implied | explicit decision with a time budget | 2 | decision below; minutes at setup |
| PS3 | Consequence named | none | vague | specific cost of being wrong | 2 | empty or wrong list; X3 |
| PS4 | Frequency named | none | approximate | specific cadence and trigger | 1 | first launch, token rejection (hypothesis cap) |
| PS5 | Success measurable | none | subjective | observable behavior change or metric | 1 | O3 measure (hypothesis cap) |
| PS6 | Scope bounded | open ended | loosely bounded | explicit in and out of scope | 2 | the P10 settings only; no new settings beyond what the popover needs |
| PS7 | Constraints known | none | some | data, platform, performance, compliance, brand | 2 | Keychain only, Defaults keys fixed, HIG settings window rules |
| PS8 | Current state known | none | anecdotal | existing behavior, workaround, or prior art documented | 2 | `PRODUCT.md` P10, P11, P13, P14 from source |

**Total:** 13 / 16
**Gate:** proceed

## Decision

> The developer decides whether JiraBar is connected to the right Jira site, with a credential Jira accepts and a query that returns their issues, within a few minutes at setup or when a sync problem sends them here; being wrong costs an empty or wrong list, or a token pasted where it should not go.

**Human goal:** complete
**Observable finish:** the status block at the top reads connected, with an issue count and a recent update time, and the window closes.
**Current workaround or alternative artifact considered:** the current Preferences window (P10): Cloud or Server picker, fields, a Test button whose result is an icon.

## Mode and surface choice

**Mode:** operate
**Surface route:** flow
**Why this is one surface:** every field feeds one result, a working sync; the status block judges that result.
**Mode collision rejected or split:** About stays a separate window (deferred, unchanged). No account switching.
**Dashboard type:** not a dashboard

## Flow facts

| Need | Capture |
| --- | --- |
| Entry | First launch (the compact window's unconfigured state offers "Open Settings"); a sync problem line with an "Open Settings" button that opens Settings with the failing field focused; ⌘, or the gear in the compact window; the status item's secondary-click menu. Resumes with every saved value. |
| Primary job | a connection Jira accepts, returning the intended issues |
| Steps | one pane, four sections in dependency order: Jira site → Sign-in → Issues → Updates. Each section validates its own fields; the status block judges the whole. |
| Exit | close the window (⌘W or the close button). Closing reschedules the refresh timer and refreshes (P2). Nothing is lost on close: values are saved as typed. |
| Risk | privacy: the token. No destructive or irreversible action exists on this surface. |
| Draft behavior | autosave as typed (debounced text fields, existing `DebounceTextField`); secrets written to the Keychain on change (existing `@FromKeychain`); a filter or preset change writes the query to the existing `jql` key at once (OD-S1). No Save button, matching macOS settings windows. |

## Question inventory

| ID | Tier | Question | Decision it drives | Frequency | Default or disclosed | Outcome |
| --- | --- | --- | --- | --- | --- | --- |
| Q1 | P0 | Is JiraBar connected and syncing my issues? | close Settings, or fix something | every open | default | O3 |
| Q2 | P1 | Which Jira site am I connecting to? | enter or correct the site | setup | default | not job-driven: required to connect |
| Q3 | P1 | Does Jira accept my sign-in, and where is it kept? | paste a new token, or trust the stored one | setup, token expiry | default | constraint (security) |
| Q4 | P1 | Which issues will it show? | pick filters or a preset, or write JQL | setup, occasional | default | O3 |
| Q5 | P2 | What do I fix when it isn't working? | go to the failing field | on failure | default when failing | O3 |
| Q6 | P2 | How often does it check Jira? | change the interval | rare | default | O5 |
| Q7 | P2 | How many issues does it show? | change the limit | rare | default | O3 |
| Q8 | P3 | Where do I get a token? | open the token page | first setup | default footnote | not job-driven: setup help |

## Object model

| Object | Identity | Ranked attributes | States | Relationships | Actions |
| --- | --- | --- | --- | --- | --- |
| Connection | the site (`<org>.atlassian.net` or the Server URL) | instance type; credential state; last successful sync; issue count | not set up, checking, connected, sign-in rejected, site unreachable, site invalid, query rejected | uses one credential and one query | check connection |
| Credential | the account (email or username) | auth type (Cloud token, Server PAT, Server password); stored in Keychain | empty, saved, rejected | belongs to a connection | replace (paste), get a token (Cloud) |
| Query | the stored `jql` text; empty means "My open issues" (OD-Q7) | match count; returned count; limit | empty (runs "My open issues"), filters (one of the combinations the filters write), custom JQL, rejected by Jira (with Jira's message) | runs on the connection | choose filters, apply a preset, write JQL, preview in Jira |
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
| Query field with match result and "Preview in Jira" | Q4 | keep | turns the JQL hint into a checkable result; now the "JQL" side of the query choice |
| Query filters (Status, Due, Updated in the last 7 days, Sort by) | Q4 | keep (new) | owner decisions OD-Q1 to OD-Q3: the common queries without writing JQL |
| Presets menu | Q4 | keep (new), disclosed in a pull-down | OD-Q2 names the "Recently updated" preset; one choice sets every filter |
| Query sent to Jira (the filters' JQL, read-only) | Q4 | keep (new), P3 | states exactly what runs, so Preview in Jira and Jira's error messages make sense |
| Issue limit | Q7 | keep | existing `maxResults`, validated |
| Refresh interval | Q6 | keep | existing values |
| Token help link | Q8 | keep | existing footnote link (Cloud) |
| Centered form with spacers | layout | replace | grouped form, the system settings layout |
| Icon-only Test result | Q3 | replace | text result with time |
| Window title "Preferences" | chrome | replace | "JiraBar Settings" (macOS naming) |
| "Query missing" as a setup problem | Q1, Q5 | delete | an empty query runs "My open issues" (OD-Q7) |

## Owner decisions, 2026-12-22

Source: owner decision interview, 2026-12-22, `elicited (owner)`, relayed by the coordinator. These are product decisions, recorded as constraints for this surface. OD-Q7 was decided earlier the same day and is already built (`DefaultQuery`, commits `48bdedf` and `4ffc5be`).

| ID | Decision | Treatment in this surface |
| --- | --- | --- |
| OD-Q1 | The Status filter offers "Unresolved" (`resolution = Unresolved`) alongside "To do", "In progress" and "Done", and "Unresolved" is the default. | `DESIGN.md` §2.3 Status; A26 |
| OD-Q2 | The filters add an "Updated in the last 7 days" switch. The "Recently updated" preset is: assigned to me, any status, updated in the last 7 days, newest first. | `DESIGN.md` §2.3 Updated switch, presets; "any status" requires an "Any status" choice in the Status filter |
| OD-Q3 | The Due filter's "Next 7 days" includes overdue issues: anything due on or before today + 7 days. "Overdue" stays as its own choice. This is the owner's choice; it differs from the recommendation made before the interview. Declined: "Next 7 days" as today to today + 7 only. | `DESIGN.md` §2.3 Due, with the footnote "Includes overdue issues."; A25 |
| OD-Q7 | An empty query runs "My open issues": `assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC`. An empty query is not a setup problem. | `DESIGN.md` §2.3, §3 (no "query empty" problem; "Not set up" names only the site and the sign-in). Supersedes, for this surface, the `PRODUCT.md` Data constraint "JQL default is empty (unconfigured)". |
| OD-S1 | No new Defaults key and no encoding inside the query. The filters are derived from the existing `jql` key; empty means the OD-Q7 default. `AGENTS.md` storage rules stay as they are. | `DESIGN.md` §2.3 storage rules, §6; A27 |

## Assumptions

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A1 | Inherited from `PRODUCT.md`. | — | RQ2 |
| A13 | "Check connection" runs the existing credential probe (P11) and then one search with the current query and `maxResults=1` to read the match count (Server `total`; Cloud has no total, so the result reads "Your query returns issues" or "returns no issues" instead of a number). | Cloud cannot show a match count without an extra count call; copy never invents one. | Fixture capture, phase 1 |
| A14 | The issue limit accepts whole numbers of 1 or more; no upper bound is enforced or stated. | Jira caps results server-side; the capped notice covers it. | Desk: Jira docs per instance type |
| A15 | Opening Settings from a sync problem focuses the failing field (token, site, or query). | — | Slice check |
| A16 | The window stays AppKit-hosted (`NSWindow` + `NSHostingController`) instead of a SwiftUI `Settings` scene, so the existing reuse logic and the AppKit secondary-click menu keep working without moving to a SwiftUI `App` lifecycle. | A later lifecycle move can swap in `Settings`/`SettingsLink` without changing the view. | Decision record in `DESIGN.md` |
| A24 | The filters always mean issues assigned to you (`assignee = currentUser()`), shown as a fixed "Assigned to: You" row, not a control. Every owner-defined query (OD-Q2, OD-Q7) is assigned to me, and "Needs you" counts only your issues (`menu-bar-popover` OD2). Team or project queries use JQL. | A person who wants a team list must write JQL. | Owner check in the slice |
| A25 | Jira evaluates `startOfDay()`, `endOfDay("+7d")` and `-7d` on its side. Atlassian's functions reference defines them relative to "the current day" and names no time zone; JiraBar does not control which one Jira uses (the Jira user's profile or the server's). The issue window labels due dates by the Mac's local day. When the two differ, near midnight, "Overdue" and "Next 7 days" can include or miss an issue by one day compared with the issue window's labels. | Copy never promises a local-day boundary for the filters. | Fixture capture with the Mac and the Jira profile in different time zones |
| A26 | "Unresolved" (`resolution = Unresolved`) relies on the workflow setting a resolution when work is done. An issue moved to a done status without a resolution still matches "Unresolved", appears in the list, and is not counted by "Needs you" (which uses the status category). | Such issues stay listed until the workflow sets a resolution. | Desk: run both queries on the owner's site and compare counts |
| A27 | Whether the Issues section opens on "Filters" or "JQL" is not stored: it is derived from the stored query each time Settings opens (OD-S1). A hand-written query that matches one of the filter combinations character for character (after trimming and collapsing spaces) opens as filters. | A person who types such a query sees filters next time; the query and its results are unchanged. | Unit test of the parser; slice check |

## Blocking facts

None. The owner decided the query filters, the "Recently updated" preset, the "Next 7 days" window and storage (OD-Q1 to OD-Q3, OD-S1) on 2026-12-22.

## Frame exit

- [x] The brief is scored, and the total is 8 or above or the acceptance is recorded.
- [x] One decision and one mode are declared.
- [x] Dashboard type is declared, or the surface is not a dashboard.
- [x] Q1 has a decision and a P0 candidate.
- [x] Every kept element has a question tag.
- [x] Mode collision is split or rejected.
- [x] All nonblocking gaps are labeled assumptions.
- [x] No unresolved blocking fact affects the next command.
