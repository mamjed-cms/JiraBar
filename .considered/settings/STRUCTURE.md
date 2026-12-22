# Structure

**Surface id:** `settings`
**Route:** `structure x operate x flow`
**Frame:** `.considered/settings/FRAME.md`
**Target:** specification-only (`.considered/settings/DESIGN.md`)
**Status:** ready
**Revision:** 5, 2026-12-22: E7 becomes the visual issue builder ("Start from", facets, the query receipt); E10 becomes "your searches in Jira" (paste, Edit in Jira, the collapsed Advanced field); actions re-scoped (owner decisions OD-Q1 to OD-Q8, OD-S1 in `FRAME.md`)
**Contract placement:** sidecar (`CONTRACT.md`); a `/* */` wrapper goes at the top of the settings view file when built.

## Assigned hand

Second of two hands drawn in one `roll --mode operate` command, assignment fixed before drawing (first to `menu-bar-popover`, second to `settings`). Kept unchanged in revision 5.

| Layer | Assigned id | Name | Law carried into the surface |
| --- | --- | --- | --- |
| Organizing axis | `exception-feed` | Exception Feed | Organized around deviations from a working connection: the status block lists what is wrong, ordered by what blocks sync first (site, then sign-in, then the query). Section order stays stable (Apple: people rely on a stable settings interface); the exceptions point into it. Inside the Issues section the same law holds: the builder shows only what deviates from a plain set of filters (a condition it cannot show, a missing restriction, Jira's rejection), each as one row with one way to fix it. |
| Depth strategy | `overview-and-drill` | Overview And Drill | The status block answers Q1 completely; each exception has one direct path into the field that fixes it. The facet rows are the overview of the query; the multi-select lists, the Advanced field and "Edit in Jira" are the drills, each one level deep. |
| Framing | `status-first` | Status First | The window opens on a direct judgment against the target (connected and syncing). No measurable state means unknown, never healthy: before the first check it says "Not checked yet", not "Connected"; a query Jira has not checked is "Saved", never "Accepted". |
| Direction | `bbc-ceefax-level-one` | BBC Ceefax Level One | Skeleton only: a fixed status header that stays at the top, category straps (the section headers), explicit receipt state ("Checking acme.atlassian.net…" then "Connected · 12:04"; "Checking with Jira…" then "Jira accepts this query."), and labels on every link. The clothes (black field, teletext palette, block type) are not carried: native settings conventions own ground, controls and colour (`MODE-09`). |

**Reproduction key and generation:** `cns-ghj4ft77/0`
**Roll method:** script
**Rejected reroll history:** none

## Zone map

| Zone | Heading in the user's words | Questions | Elements | Object | Order rationale |
| --- | --- | --- | --- | --- | --- |
| S | Is JiraBar syncing? | Q1, Q5 | E1, E2, E3 | Connection | Status first: the judgment, then its time, then the fixes |
| C | Your Jira site and sign-in | Q2, Q3, Q8 | E4, E5, E6 | Connection, Credential | Site before sign-in: the credential is checked against the site |
| Q | Which issues, and how often | Q4, Q6, Q7, Q9, Q10, Q11 | E7, E8, E9, E10 | Query, Facet catalogue, Search link, Schedule | Needs a working sign-in to load its lists; picking leads, the ways in from Jira follow, the hand-written query is last and closed |

Zone headings are structure labels; rendered section headers are "Jira site", "Sign-in", "Issues", "Jira search", "Updates" (`HON-06`). Zone Q renders as the last three sections.

## Hierarchy table

| ID | Element | Answers question | Tier | Devices and points | Position or disclosure | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | Connection judgment: symbol plus one sentence ("Connected to acme.atlassian.net · 12 issues") | Q1 | P0 | position 2 + size 2 (`.headline`) + whitespace 1 = 5 | top of the window, outside the form sections, never scrolls | The only element that says the window can be closed |
| E2 | Last successful update ("Updated 2 min ago") | Q5 | P2 | 0 (caption, secondary) | under E1 | Same source as the compact window's sync rail |
| E3 | Fix links, one per exception, in blocking order | Q5 | P2 | weight 1 (link) | under E2, only when something fails | Each focuses the field that fixes it |
| E4 | Jira site: Cloud or Server picker; org name or Server URL | Q2 | P1 | enclosure 1 + weight 1 | section "Jira site" | Existing labels kept |
| E5 | Sign-in: email or username, token or password, auth type (Server), "Check connection", Keychain note | Q3 | P1 | enclosure 1 + weight 1 | section "Sign-in" | Check result in text, with time |
| E6 | Token help link | Q8 | P3 | 0 | footnote under the token field (Cloud) or the auth type (Server) | Existing copy |
| E7 | Which issues: the builder. Its parts, in order: E7.1 "Start from" pop-up (the four presets, then the starred saved filters); E7.2 Assigned to (segmented) and Status (pop-up); E7.3 Projects, Issue types, Priority (multi-select, loaded from Jira); E7.4 Due (pop-up) and the switches Watching, Reported by me, Updated in the last 7 days; E7.5 exception rows, shown only when they apply: the saved filter in use, conditions the filters cannot show, "can't be shown as filters", "needs a filter"; E7.6 the query receipt (Jira's check after a change) | Q4, Q9, Q10 | P1 | enclosure 1 + weight 1 (the section); E7.5 and E7.6 are footnote weight inside it | section "Issues", first rows | Every value is a native control; nothing in it requires typing JQL (OD-Q1). E7.5 and E7.6 carry the Exception Feed law inside the section |
| E8 | Issue limit ("Show up to 10 issues") | Q7 | P2 | enclosure 1 | section "Issues", last row | Whole number of 1 or more |
| E9 | Refresh interval ("Check every 5 minutes") | Q6 | P2 | enclosure 1 | section "Updates" | Existing values |
| E10 | Your searches in Jira: E10.1 "From a Jira link or query" with the system Paste button and its receipt; E10.2 "Edit in Jira"; E10.3 "Advanced" disclosure (collapsed) holding the editable JQL field | Q10, Q11 | P3 | 0 (rows at footnote weight; the disclosure closed) | section "Jira search", between "Issues" and "Updates" | Advanced opens by itself only when the query cannot be shown as filters (OD-Q6) |

## Action table

| ID | Action | Scope | Tier | Treatment | Risk | Label | Disabled rule | Loading | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Check the site, credential and query | S1 | primary | prominent system button, Return when a sign-in field is focused | safe | Check connection | enabled whenever fields are non-empty; with an empty required field it stays enabled and the result names the empty field (`ACT-17`) | label becomes "Checking…" at the same width; E1 reads "Checking acme.atlassian.net…"; second press ignored | trailing, last row of "Sign-in" |
| A2 | Fill the builder from a preset or a starred saved filter | S2 | secondary | system pop-up button; shows the preset or filter the builder matches, or "Custom" | reversible: Undo in the receipt, which also names any conditions the filters cannot show that it removed | Start from | always enabled; the saved filters part of its menu carries its own loading, failed and empty items | the saved filters part shows "Loading saved filters…" as a disabled item | first row of "Issues" |
| A3 | Fill the builder from a pasted Jira link or JQL | S2 | secondary | the system `PasteButton` (reads the clipboard only when clicked) | reversible: Undo in the receipt | Paste | enabled; with no text on the clipboard the system button is dimmed by the system, and the row's footnote says what to copy | none (reads locally, never fetches the link) | trailing on the "From a Jira link or query" row |
| A4 | Open the Atlassian API token page | S3 | tertiary | link | safe | Get API token | Cloud only; hidden for Server | none | footnote under the token field |
| A5 | Open the current query in Jira's issue search | S3 | tertiary | link with the system "opens in browser" arrow | safe | Edit in Jira | enabled; with no valid site, pressing it says "Add your Jira site first." under the row | none | "Edit in Jira" row of "Jira search" |
| A6 | Stop using the saved filter | S3 | tertiary | borderless button on the saved-filter row | reversible: pick the filter again from "Start from" | Remove saved filter | shown only while a saved filter is in use | none (writes at once) | trailing on the saved-filter row |
| A7 | Put back the query as it was before the last replacement | S4 | overflow (exists only inside a receipt) | borderless button | safe | Undo | shown only in a receipt for a preset, saved filter, paste or "Start over" that replaced the query; gone after the next change or when the window closes | none | trailing in the receipt |
| A8 | Reload a facet list that failed | S4 | overflow (exists only in a failed list) | bordered small button inside the list | safe | Try again | shown only in the failed state | the list returns to "Loading…" | inside the multi-select list or the saved filters menu item |
| A9 | Replace a query the filters cannot show with "My open issues" | S4 | overflow (exists only in that state) | borderless button on the "can't be shown as filters" row | reversible: Undo in the receipt | Start over | shown only when the query cannot be shown as filters | none (writes at once) | trailing on that row |

## Layout and state plan

**Target viewport or medium:** one `NSWindow` titled "JiraBar Settings", titled and closable only (minimize and zoom dimmed, per Apple's settings guidance), not resizable, width 500 pt, height to content up to the screen's visible height, then the form scrolls under the fixed status block. Grouped `Form`.
**Reading order and P0 placement:** status block (E1 to E3) → Jira site → Sign-in → Issues → Jira search → Updates. Tab order follows it.
**Default disclosure:** all sections open; Server-only and basic-auth fields appear only for their mode (existing behaviour). "Advanced" is collapsed every time Settings opens, except when the stored query cannot be shown as filters, when it opens expanded. Multi-select lists open in a popover on request. Exception rows (E7.5) and receipts (E7.6, E10.1) appear only when they apply.
**Responsive priority behavior:** fixed-width window; at the largest text size the form grows taller and scrolls, and the status block keeps its top position. Long selection summaries truncate in the middle of the row value with the full list as the accessibility value and tooltip.
**Data regions and freshness budgets:** the status block reads the same snapshot state as the compact window; "Check connection" refreshes it. The facet lists load when Settings opens with a site and a credential present, and again when either changes; they live only while the window is open (P12).
**Required empty, loading, partial, stale, error, no-permission, and overflow behavior:** full table in `DESIGN.md` §3.

## Deleted or deferred

| Item | Deleted or deferred | Why |
| --- | --- | --- |
| Centered form with spacers | deleted | grouped form is the system settings layout |
| Icon-only Test result | deleted | replaced by a text judgment with time; the symbol stays as a companion |
| Window title "Preferences" | replaced | "JiraBar Settings" |
| Toolbar panes | not used | one pane of five sections; Apple: no multiple panes means the title "App Name Settings" |
| Remove credentials control | deferred | not in the current product; no evidence |
| Launch at login | deferred | not in the current product; no evidence |
| An empty query as a setup problem | deleted | an empty query runs "My open issues" (OD-Q7) |
| "Find issues with: Filters / JQL" switch | deleted | raw JQL is never a peer mode (OD-Q6) |
| Fixed "Assigned to: You" row | deleted | Assigned to is a facet (OD-Q2) |
| Sort by filter | deleted | not among the owner's facets; the builder sorts newest updated first and keeps any other sort it reads (A37) |
| "Preview in Jira" | replaced | "Edit in Jira" (OD-Q5) |
| Match count in the query result and the check result | deleted | the owner declined a live count |
| "Replace your JQL query?" alert | deleted | a replacement applies at once with a receipt that names what it removed, and Undo (`ACT-18`) |
| Status categories loaded from Jira | not used | the Status choices are fixed by OD-Q2; `/statuscategory` (P24) is not needed |

## Canonical contract

Identical to `.considered/settings/CONTRACT.md`.

```text
CONSIDERED-CONTRACT v1
THESIS:     Settings opens with a plain judgment of whether JiraBar is syncing and what to fix, then lets the developer choose their issues by picking presets, saved filters and facets, never by writing a query; it refuses a bare form whose only feedback is an unlabeled icon and whose way in is a JQL box.
DECISION:   The developer decides whether JiraBar is connected to the right site with an accepted credential and shows the issues they mean, chosen by picking, within a few minutes at setup or after a sync problem; being wrong costs an empty or wrong list or a token pasted where it should not go.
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
  Q9 [P2] Does Jira accept the issues I picked? -> Q
  Q10 [P3] Can I use a search I already have in Jira? -> Q
  Q11 [P3] What exactly does JiraBar ask Jira for? -> Q
ZONES:
  S "Is JiraBar syncing?" :: Q1,Q5 :: E1,E2,E3
  C "Your Jira site and sign-in" :: Q2,Q3,Q8 :: E4,E5,E6
  Q "Which issues, and how often" :: Q4,Q6,Q7,Q9,Q10,Q11 :: E7,E8,E9,E10
HIERARCHY:
  P0 E1 - the connection judgment is the only thing that tells the developer they can close the window, and every field exists to change it
  P1 E4, E5, E7
  P2 E2, E3, E8, E9
  P3 E6, E10
  P4 chrome: window title, close button, section headers, field footnotes
ACTIONS:
  S1 primary "Check connection" safe
  S2 secondary "Start from" reversible
  S2 secondary "Paste" reversible
  S3 tertiary "Get API token" safe
  S3 tertiary "Edit in Jira" safe
  S3 tertiary "Remove saved filter" reversible
  S4 overflow "Undo" safe
  S4 overflow "Try again" safe
  S4 overflow "Start over" reversible
DELETED:    centered form with spacers - the grouped form is the system settings layout; icon-only Test result - replaced by a text judgment with a time; Preferences window title - macOS names this window App Name Settings; an empty query as a setup problem - an empty query runs My open issues (OD-Q7); Filters or JQL switch - raw JQL lives only under a collapsed Advanced disclosure (OD-Q6); fixed Assigned to You row - Assigned to is a facet (OD-Q2); Sort by filter - not an owner facet, the builder sorts newest updated first; Preview in Jira - replaced by Edit in Jira (OD-Q5); live match count - declined by the owner; Replace Query alert - a replacement applies with a receipt that names what it removed, and Undo
ROLL:       exception-feed, overview-and-drill, status-first, bbc-ceefax-level-one, cns-ghj4ft77/0
```

## Principles Applied

### Choosing issues

- COMP-15 (presets before pickers): "Start from" is the first row of the Issues section; one choice sets every facet, so most people never touch a facet.
- IA-22 (three to five global filters): the facets are this form's fields, not filters over a data view, so all nine stay visible as one labelled native control each; the presets carry the short path, and the four least-used facets (Due and the three switches) sit after the three lists.
- IA-23 (active filters shown as content): every row's value names its selection ("Mobile App and 2 more", "Any priority"); "Start from" names the preset or saved filter the facets match, or "Custom"; a saved filter in use gets its own row with "Remove saved filter".
- IA-24 (deliberate defaults): the default state is "My open issues" and writes `""` (OD-Q3, OD-Q7, OD-S1).
- ACT-20 (toggles are state): Watching, Reported by me and Updated in the last 7 days are switches because each takes complete effect on flip (writes the query at once).
- CONT-06 (controls carry their consequences): "Next 7 days" carries "Includes overdue issues." (OD-Q8); the limit carries "“Needs you” checks only the issues shown."; the builder's footnote states its sort ("Newest updated first.").

### Replacing and recovering

- ACT-18 and ACT-19 (optimistic with undo; confirmation content): a preset, saved filter, paste or "Start over" that replaces conditions the filters cannot show applies at once; its receipt names what it removed ("Removed: sprint in openSprints()") and offers Undo until the next change or the window closes.
- STATE-03 (errors are actionable): a rejected token, unreachable site, invalid site, rejected query, failed list and another site's link each name the cause and the field or action that fixes it. Jira's own message is shown for a rejected query (owner).
- HON-04 (outcome copy states what the system verifiably did): a change reads "Saved" until Jira answers; "Jira accepts this query." appears only after a successful check.
- COMP-14 (no nested overlays): the multi-select popover opens nothing further; no alert sheets remain on this surface.

### Platform and access

- FORM-02 (no step is a dead end): closing the window is always available and loses nothing, because values save as they change; the status block says what still blocks sync.
- FORM-03 (inputs look like inputs): native bordered text, secure and search fields in a grouped form.
- ACT-17 (never disable silently): "Check connection" and "Edit in Jira" stay enabled and explain on press; the Paste button's dimming is the system's, with the row footnote saying what to copy.
- COMP-19 (native controls wear the theme): system controls only (segmented control, pop-up buttons, switches, popovers, `PasteButton`, `DisclosureGroup`); no custom field chrome, no hand-made glass.
- A11Y-07 and A11Y-08: every control is reachable in reading order; list loads, failures, receipts and Jira's check are announced.
- MODE-09 and MODE-10: native settings conventions own the window; the dealt direction lands as the fixed status header and the explicit receipt lines.
- HON-01: the Keychain note states only P14 facts; list behaviour states only P21 to P27 facts.

## Structure exit

- [x] Every zone answers ranked questions and has 3 to 7 distinct elements.
- [x] Exactly one P0 and three to five P1 elements are declared.
- [x] P4 chrome is explicitly demoted.
- [x] Every action has scope, tier, risk, and state behavior.
- [x] Contract is valid in its wrapper or sidecar form.
