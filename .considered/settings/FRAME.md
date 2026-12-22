# Frame

**Surface id:** `settings`
**Route:** `frame x operate x flow`
**Delivery:** specification
**Target:** `JiraBar/Views/PreferencesView.swift`, `AppDelegate.openPreferencesWindow`; specification-only, no source change
**Status:** ready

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
| Draft behavior | autosave as typed (debounced text fields, existing `DebounceTextField`); secrets written to the Keychain on change (existing `@FromKeychain`). No Save button, matching macOS settings windows. |

## Question inventory

| ID | Tier | Question | Decision it drives | Frequency | Default or disclosed | Outcome |
| --- | --- | --- | --- | --- | --- | --- |
| Q1 | P0 | Is JiraBar connected and syncing my issues? | close Settings, or fix something | every open | default | O3 |
| Q2 | P1 | Which Jira site am I connecting to? | enter or correct the site | setup | default | not job-driven: required to connect |
| Q3 | P1 | Does Jira accept my sign-in, and where is it kept? | paste a new token, or trust the stored one | setup, token expiry | default | constraint (security) |
| Q4 | P1 | Which issues will it show? | edit the query | setup, occasional | default | O3 |
| Q5 | P2 | What do I fix when it isn't working? | go to the failing field | on failure | default when failing | O3 |
| Q6 | P2 | How often does it check Jira? | change the interval | rare | default | O5 |
| Q7 | P2 | How many issues does it show? | change the limit | rare | default | O3 |
| Q8 | P3 | Where do I get a token? | open the token page | first setup | default footnote | not job-driven: setup help |

## Object model

| Object | Identity | Ranked attributes | States | Relationships | Actions |
| --- | --- | --- | --- | --- | --- |
| Connection | the site (`<org>.atlassian.net` or the Server URL) | instance type; credential state; last successful sync; issue count | not set up, checking, connected, sign-in rejected, site unreachable, site invalid, query rejected | uses one credential and one query | check connection |
| Credential | the account (email or username) | auth type (Cloud token, Server PAT, Server password); stored in Keychain | empty, saved, rejected | belongs to a connection | replace (paste), get a token (Cloud) |
| Query | the JQL text | match count; returned count; limit | empty, valid, rejected by Jira (with Jira's message) | runs on the connection | preview in Jira |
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
| Query field with match result and "Preview in Jira" | Q4 | keep | turns the JQL hint into a checkable result |
| Issue limit | Q7 | keep | existing `maxResults`, validated |
| Refresh interval | Q6 | keep | existing values |
| Token help link | Q8 | keep | existing footnote link (Cloud) |
| Centered form with spacers | layout | replace | grouped form, the system settings layout |
| Icon-only Test result | Q3 | replace | text result with time |
| Window title "Preferences" | chrome | replace | "JiraBar Settings" (macOS naming) |

## Assumptions

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A1 | Inherited from `PRODUCT.md`. | — | RQ2 |
| A13 | "Check connection" runs the existing credential probe (P11) and then one search with the current query and `maxResults=1` to read the match count (Server `total`; Cloud has no total, so the result reads "Your query returns issues" or "returns no issues" instead of a number). | Cloud cannot show a match count without an extra count call; copy never invents one. | Fixture capture, phase 1 |
| A14 | The issue limit accepts whole numbers of 1 or more; no upper bound is enforced or stated. | Jira caps results server-side; the capped notice covers it. | Desk: Jira docs per instance type |
| A15 | Opening Settings from a sync problem focuses the failing field (token, site, or query). | — | Slice check |
| A16 | The window stays AppKit-hosted (`NSWindow` + `NSHostingController`) instead of a SwiftUI `Settings` scene, so the existing reuse logic and the AppKit secondary-click menu keep working without moving to a SwiftUI `App` lifecycle. | A later lifecycle move can swap in `Settings`/`SettingsLink` without changing the view. | Decision record in `DESIGN.md` |

## Blocking facts

None.

## Frame exit

- [x] The brief is scored, and the total is 8 or above or the acceptance is recorded.
- [x] One decision and one mode are declared.
- [x] Dashboard type is declared, or the surface is not a dashboard.
- [x] Q1 has a decision and a P0 candidate.
- [x] Every kept element has a question tag.
- [x] Mode collision is split or rejected.
- [x] All nonblocking gaps are labeled assumptions.
- [x] No unresolved blocking fact affects the next command.
