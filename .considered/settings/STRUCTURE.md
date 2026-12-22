# Structure

**Surface id:** `settings`
**Route:** `structure x operate x flow`
**Frame:** `.considered/settings/FRAME.md`
**Target:** specification-only (`.considered/settings/DESIGN.md`)
**Status:** ready
**Revision:** 4, 2026-12-22: query filters and presets inside E7, the read-only query line E10, actions A4 and A5 (owner decisions OD-Q1 to OD-Q3, OD-Q7, OD-S1 in `FRAME.md`)
**Contract placement:** sidecar (`CONTRACT.md`); a `/* */` wrapper goes at the top of the settings view file when built.

## Assigned hand

Second of two hands drawn in one `roll --mode operate` command, assignment fixed before drawing (first to `menu-bar-popover`, second to `settings`).

| Layer | Assigned id | Name | Law carried into the surface |
| --- | --- | --- | --- |
| Organizing axis | `exception-feed` | Exception Feed | Organized around deviations from a working connection: the status block lists what is wrong, ordered by what blocks sync first (site, then sign-in, then query). Section order stays stable (Apple: people rely on a stable settings interface); the exceptions point into it. |
| Depth strategy | `overview-and-drill` | Overview And Drill | The status block answers Q1 completely; each exception has one direct path into the field that fixes it ("Update token" focuses the token field). Query results drill out to Jira through "Preview in Jira". |
| Framing | `status-first` | Status First | The window opens on a direct judgment against the target (connected and syncing). No measurable state means unknown, never healthy: before the first check it says "Not checked yet", not "Connected". |
| Direction | `bbc-ceefax-level-one` | BBC Ceefax Level One | Skeleton only: a fixed status header that stays at the top, category straps (the four section headers), explicit receipt state ("Checking acme.atlassian.net…" then "Connected · 12:04"), and labels on every link. The clothes (black field, teletext palette, block type) are not carried: native settings conventions own ground, controls and colour (`MODE-09`). |

**Reproduction key and generation:** `cns-ghj4ft77/0`
**Roll method:** script
**Rejected reroll history:** none

## Zone map

| Zone | Heading in the user's words | Questions | Elements | Object | Order rationale |
| --- | --- | --- | --- | --- | --- |
| S | Is JiraBar syncing? | Q1, Q5 | E1, E2, E3 | Connection | Status first: the judgment, then its time, then the fixes |
| C | Your Jira site and sign-in | Q2, Q3, Q8 | E4, E5, E6 | Connection, Credential | Site before sign-in: the credential is checked against the site |
| Q | Which issues, and how often | Q4, Q6, Q7 | E7, E8, E9, E10 | Query, Schedule | Needs a working sign-in to check; the query choice leads, its exact text follows |

Zone headings are structure labels; rendered section headers are "Jira site", "Sign-in", "Issues", "Updates" (`HON-06`).

## Hierarchy table

| ID | Element | Answers question | Tier | Devices and points | Position or disclosure | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | Connection judgment: symbol plus one sentence ("Connected to acme.atlassian.net · 12 issues") | Q1 | P0 | position 2 + size 2 (`.headline`) + whitespace 1 = 5 | top of the window, outside the form sections, never scrolls | The only element that says the window can be closed |
| E2 | Last successful update ("Updated 2 min ago") | Q5 | P2 | 0 (caption, secondary) | under E1 | Same source as the compact window's sync rail |
| E3 | Fix links, one per exception, in blocking order | Q5 | P2 | weight 1 (link) | under E2, only when something fails | Each focuses the field that fixes it |
| E4 | Jira site: Cloud or Server picker; org name or Server URL | Q2 | P1 | enclosure 1 + weight 1 | section "Jira site" | Existing labels kept |
| E5 | Sign-in: email or username, token or password, auth type (Server), "Check connection", Keychain note | Q3 | P1 | enclosure 1 + weight 1 | section "Sign-in" | Check result in text, with time |
| E6 | Token help link | Q8 | P3 | 0 | footnote under the token field (Cloud) or the auth type (Server) | Existing copy |
| E7 | Which issues: "Find issues with" (Filters, JQL). Filters: "Assigned to: You", Status, Due, "Updated in the last 7 days", "Sort by", and a "Presets" pull-down. JQL: the query field (monospaced, 3 to 5 lines). Match result and "Preview in Jira" on both sides | Q4 | P1 | enclosure 1 + weight 1 | section "Issues"; opens on the side the stored query fits (A27) | Jira's own error message when rejected; defaults are "My open issues" (OD-Q1, OD-Q7) |
| E10 | The query the filters send, read-only ("Query sent to Jira") | Q4 | P3 | 0 (footnote, monospaced, secondary) | Filters side only, under the filters | Exact text that "Preview in Jira" opens |
| E8 | Issue limit ("Show up to 10 issues") | Q7 | P2 | enclosure 1 | section "Issues" | Whole number of 1 or more |
| E9 | Refresh interval ("Check every 5 minutes") | Q6 | P2 | enclosure 1 | section "Updates" | Existing values |

## Action table

| ID | Action | Scope | Tier | Treatment | Risk | Label | Disabled rule | Loading | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Check the site, credential and query | S1 | primary | prominent system button, Return when a sign-in field is focused | safe | Check connection | enabled whenever fields are non-empty; with an empty required field it stays enabled and the result names the empty field (`ACT-17`) | label becomes "Checking…" at the same width; E1 reads "Checking acme.atlassian.net…"; second press ignored | trailing, last row of "Sign-in" |
| A2 | Open the Atlassian API token page | S2 | tertiary | link | safe | Get API token | Cloud only; hidden for Server | none | footnote under the token field |
| A3 | Open the current query in Jira's issue search | S2 | tertiary | link | safe | Preview in Jira | enabled when the site is valid; otherwise the result line says the site is not set | none | trailing in the query result line |
| A4 | Set every filter from a preset | S2 | tertiary | borderless pull-down menu; a checkmark on the preset the filters match | safe (reversible: pick other filters) | Presets | Filters side only; always enabled there | none (writes at once) | trailing on the "Find issues with" row |
| A5 | Replace a custom JQL query with the default filters | S2 | overflow (reachable only through the "Filters" segment while the stored query is custom) | destructive-role button in an alert; "Cancel" is the default button | destructive: the custom query is overwritten and cannot be restored | Replace Query | shown only in the alert | none | alert sheet on the settings window, after choosing "Filters" |

## Layout and state plan

**Target viewport or medium:** one `NSWindow` titled "JiraBar Settings", titled and closable only (minimize and zoom dimmed, per Apple's settings guidance), not resizable, width 500 pt, height to content. Grouped `Form`.
**Reading order and P0 placement:** status block (E1 to E3) → Jira site → Sign-in → Issues → Updates. Tab order follows it.
**Default disclosure:** all sections open; Server-only and basic-auth fields appear only for their mode (existing behaviour). The Issues section shows one side at a time: Filters when the stored query is empty or one of the filter combinations, JQL otherwise (A27).
**Responsive priority behavior:** fixed-width window; at the largest text size the form grows taller, and the status block keeps its top position.
**Data regions and freshness budgets:** the status block reads the same snapshot state as the compact window; "Check connection" refreshes it.
**Required states:** full table in `DESIGN.md` §3.

## Deleted or deferred

| Item | Deleted or deferred | Why |
| --- | --- | --- |
| Centered form with spacers | deleted | grouped form is the system settings layout |
| Icon-only Test result | deleted | replaced by a text judgment with time; the symbol stays as a companion |
| Window title "Preferences" | replaced | "JiraBar Settings" |
| Toolbar panes | not used | one pane of four sections; Apple: no multiple panes means the title "App Name Settings" |
| Remove credentials control | deferred | not in the current product; no evidence |
| Launch at login | deferred | not in the current product; no evidence |
| An empty query as a setup problem | deleted | an empty query runs "My open issues" (OD-Q7) |
| Assignee, project or priority filters | not used | the filters always mean your issues (A24); other queries use JQL |

## Canonical contract

Identical to `.considered/settings/CONTRACT.md`.

```text
CONSIDERED-CONTRACT v1
THESIS:     Settings opens with a plain judgment of whether JiraBar is syncing and what to fix, then the fields in dependency order; it refuses a bare form whose only feedback is an unlabeled icon.
DECISION:   The developer decides whether JiraBar is connected to the right site with an accepted credential and the right query, within a few minutes at setup or after a sync problem; being wrong costs an empty or wrong list or a token pasted where it should not go.
MODE:       operate
QUESTIONS:
  Q1 [P0] Is JiraBar connected and syncing my issues? -> S
  Q2 [P1] Which Jira site am I connecting to? -> C
  Q3 [P1] Does Jira accept my sign-in, and where is it kept? -> C
  Q4 [P1] Which issues will it show? -> Q
  Q5 [P2] What do I fix when it is not working? -> S
  Q6 [P2] How often does it check Jira? -> Q
  Q7 [P2] How many issues does it show? -> Q
  Q8 [P3] Where do I get a token? -> C
ZONES:
  S "Is JiraBar syncing?" :: Q1,Q5 :: E1,E2,E3
  C "Your Jira site and sign-in" :: Q2,Q3,Q8 :: E4,E5,E6
  Q "Which issues, and how often" :: Q4,Q6,Q7 :: E7,E8,E9,E10
HIERARCHY:
  P0 E1 - the connection judgment is the only thing that tells the developer they can close the window, and every field exists to change it
  P1 E4, E5, E7
  P2 E2, E3, E8, E9
  P3 E6, E10
  P4 chrome: window title, close button, section headers, field footnotes
ACTIONS:
  S1 primary "Check connection" safe
  S2 tertiary "Get API token" safe
  S2 tertiary "Preview in Jira" safe
  S2 tertiary "Presets" safe
  S2 overflow "Replace Query" destructive
DELETED:    centered form with spacers - the grouped form is the system settings layout; icon-only Test result - replaced by a text judgment with a time; Preferences window title - macOS names this window App Name Settings; an empty query as a setup problem - an empty query runs My open issues (OD-Q7)
ROLL:       exception-feed, overview-and-drill, status-first, bbc-ceefax-level-one, cns-ghj4ft77/0
```

## Principles Applied

- FORM-02 (no step is a dead end): closing the window is always available and loses nothing, because values save as typed; the status block says what still blocks sync.
- FORM-03 (inputs look like inputs): native bordered text and secure fields in a grouped form.
- ACT-17 (never disable silently): "Check connection" stays enabled; an empty field is named in the result instead of a dimmed button.
- ACT-20 (toggles are state, flows get setup affordances): the instance type is a picker that swaps the field set, not a toggle; connection is a check with a result.
- CONT-06 (controls carry their consequences): the interval reads "Check every 5 minutes"; the limit reads "Show up to 10 issues" with "“Needs you” checks only the issues shown." beneath it; "Next 7 days" carries "Includes overdue issues." (OD-Q3); the filters show the exact query they send (E10).
- ACT-08 and ACT-19 (destructive actions and confirmation content): replacing a custom query names the query and the effect ("replaces it with “My open issues”, and JiraBar can't bring it back"); "Cancel" is the default button.
- STATE-03 (errors are actionable): rejected token, unreachable site, invalid site and rejected query each name the cause and the field.
- COMP-19 (native controls wear the theme): system controls only; no custom field chrome.
- MODE-09 and MODE-10: native settings conventions own the window; the dealt direction lands as the fixed status header with explicit receipt state.
- HON-01: the Keychain note states only P14 facts.

## Structure exit

- [x] Every zone answers ranked questions and has 3 to 7 distinct elements.
- [x] Exactly one P0 and three to five P1 elements are declared.
- [x] P4 chrome is explicitly demoted.
- [x] Every action has scope, tier, risk, and state behavior.
- [x] Contract is valid in its wrapper or sidecar form.
