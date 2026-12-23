# Structure

**Surface id:** `settings`
**Route:** `structure x operate x flow`
**Frame:** `.considered/settings/FRAME.md`
**Target:** specification-only (`.considered/settings/DESIGN.md`)
**Status:** ready
**Revision:** 8, 2026-12-22: owner override OD-Q15, the site, Jira URL and Advanced fields also save when focus leaves them, and closing still discards an unsaved edit (`DESIGN.md` §12). Revision 7, 2026-12-22: the review of revision 6 applied (F1 to F17; F3 as the owner decided, OD-Q14): the site and Advanced fields save on Return only and closing discards an unsaved edit; Esc no longer closes the window; the check line shows only its time; "Start over" becomes "Use My open issues"; saved-filter load states leave the "Start from" menu; E7.5 and E7.6 lead lines move to `.callout`; the shared visual language (OD-V1) applied as principles below; actions A1, A2, A7, A8 and A9 and the layout plan revised. Changes are listed in `DESIGN.md` §12. Revision 6, 2026-12-22: the review of revision 5 applied except F14 (declined, OD-Q9): E10's rows move into the Issues section after the facets; every query receipt shows in E7.6; E1 and E2 take macOS text-style sizes and E1 sits in a `safeAreaBar` above the form; "Undo" becomes "Put back query"; the section "Updates" becomes "Refresh"; actions A3, A7 and A8 and the layout plan revised. Changes are listed in `DESIGN.md` §12. Revision 5, 2026-12-22: E7 becomes the visual issue builder ("Start from", facets, the query receipt); E10 becomes "your searches in Jira" (paste, Edit in Jira, the collapsed Advanced field); actions re-scoped (owner decisions OD-Q1 to OD-Q8, OD-S1 in `FRAME.md`)
**Contract placement:** sidecar (`CONTRACT.md`); a `/* */` wrapper goes at the top of the settings view file when built.

## Assigned hand

Second of two hands drawn in one `roll --mode operate` command, assignment fixed before drawing (first to `menu-bar-popover`, second to `settings`). Kept unchanged in revision 5.

| Layer | Assigned id | Name | Law carried into the surface |
| --- | --- | --- | --- |
| Organizing axis | `exception-feed` | Exception Feed | Organized around deviations from a working connection: the status block lists what is wrong, ordered by what blocks sync first (site, then sign-in, then the query). Section order stays stable (Apple: people rely on a stable settings interface); the exceptions point into it. Inside the Issues section the same law holds: the builder shows only what deviates from a plain set of filters (a condition it cannot show, a missing restriction, Jira's rejection), each as one row with one way to fix it. |
| Depth strategy | `overview-and-drill` | Overview And Drill | The status block answers Q1 completely; each exception has one direct path into the field that fixes it. The facet rows are the overview of the query; the multi-select lists, the Advanced field and "Edit in Jira" are the drills, each one level deep. |
| Framing | `status-first` | Status First | The window opens on a direct judgment against the target (connected and syncing). No measurable state means unknown, never healthy: before the first check it says "Not checked yet", not "Connected"; a query Jira has not checked is "Saved", never "Accepted". |
| Direction | `bbc-ceefax-level-one` | BBC Ceefax Level One | Skeleton only: a fixed status header that stays at the top, category straps (the section headers), explicit receipt state ("Checking acme.atlassian.net…" then E1 "Connected to acme.atlassian.net" with "Checked 12:04" beside the button; "Checking with Jira…" then "Jira accepts this query."), and labels on every link. The clothes (black field, teletext palette, block type) are not carried: native settings conventions own ground, controls and colour (`MODE-09`). |

**Reproduction key and generation:** `cns-ghj4ft77/0`
**Roll method:** script
**Rejected reroll history:** none

## Zone map

| Zone | Heading in the user's words | Questions | Elements | Object | Order rationale |
| --- | --- | --- | --- | --- | --- |
| S | Is JiraBar syncing? | Q1, Q5 | E1, E2, E3 | Connection | Status first: the judgment, then its time, then the fixes |
| C | Your Jira site and sign-in | Q2, Q3, Q8 | E4, E5, E6 | Connection, Credential | Site before sign-in: the credential is checked against the site |
| Q | Which issues, and how often | Q4, Q6, Q7, Q9, Q10, Q11 | E7, E8, E9, E10 | Query, Facet catalogue, Search link, Schedule | Needs a working sign-in to load its lists; picking leads, the ways in from Jira follow, the hand-written query is last and closed |

Zone headings are structure labels; rendered section headers are "Jira site", "Sign-in", "Issues", "Refresh" (`HON-06`). Zone Q renders as the last two sections: "Issues" holds the whole Query object (the builder, its receipts, paste, "Edit in Jira", "Advanced") and the limit, as consecutive system section groups under one header; "Refresh" holds the interval.

## Hierarchy table

| ID | Element | Answers question | Tier | Devices and points | Position or disclosure | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | Connection judgment: symbol plus one sentence ("Connected to acme.atlassian.net") | Q1 | P0 | position 2 + size 2 (`.title2`, 17 pt, against the 13 pt body and section headers) + whitespace 1 = 5 | top of the window in a `safeAreaBar` above the form, never scrolls | The only element that says the window can be closed, and the window's one anchor (OD-V1); at most two lines, `{site}` the host only |
| E2 | The synced query's count and the last successful update ("12 issues · updated 2 min ago"), or "Your changes apply at the next refresh · updated {age}" | Q5 | P2 | 0 (`.callout`, 12 pt, secondary) | under E1 | Same source as the compact window's sync rail and the same terms (OD-V1); names only the query the last sync ran |
| E3 | Fix links, one per exception, in blocking order ("Edit site", "Edit sign-in", "Edit query", "Add username") | Q5 | P2 | weight 1 (link) | under E2, only when something fails | Each focuses the field that fixes it |
| E4 | Jira site: Cloud or Server picker; org name or Server URL | Q2 | P1 | enclosure 1 + weight 1 | section "Jira site" | Existing labels kept; the address saves on Return or when focus leaves the field, and a close discards an unsaved edit (OD-Q14, OD-Q15) |
| E5 | Sign-in: email or username, token or password, auth type (Server), "Check connection", Keychain note | Q3 | P1 | enclosure 1 + weight 1 | section "Sign-in" | The check's time beside the button ("Checked 12:04"); the verdict is E1's |
| E6 | Token help link | Q8 | P3 | 0 | footnote under the token field (Cloud) or the auth type (Server) | Existing copy |
| E7 | Which issues: the builder. Its parts, in order: E7.1 "Start from" pop-up (the four presets, then the starred saved filters); E7.2 Assigned to (segmented) and Status (pop-up); E7.3 Projects, Issue types, Priority (multi-select, loaded from Jira); E7.4 Due (pop-up) and the switches Watching, Reported by me, Updated in the last 7 days; E7.5 exception rows, shown only when they apply: the saved filter in use, conditions the filters cannot show, "can't be shown as filters", "needs a filter"; E7.6 the query receipt: every receipt for a change made in this window (a replacement and what it replaced, a paste, an Advanced edit, "Put back query", Jira's check) | Q4, Q9, Q10 | P1 | enclosure 1 + weight 1 (the section); E7.5 and E7.6 lead lines, Jira's messages and JQL text at `.callout` (12 pt), explanation lines at footnote weight (F13) | section "Issues": E7.1 and E7.2 in the first group (the saved-filter status line, when shown, under E7.1), E7.3 in the second, E7.4 in the third (OD-Q9: all visible, grouped by spacing), then E7.5, then E7.6 | Every value is a native control; nothing in it requires typing JQL (OD-Q1). E7.5 and E7.6 carry the Exception Feed law inside the section |
| E8 | Issue limit ("Issue limit · 10 issues") | Q7 | P2 | enclosure 1 | section "Issues", last group | Whole number of 1 or more |
| E9 | Refresh interval ("Refresh every · 5 minutes") | Q6 | P2 | enclosure 1 | section "Refresh" | Existing values; one term for the refresh (OD-V1) |
| E10 | Your searches in Jira: E10.1 "From a Jira link or query" with the system Paste button (its footnote always visible; its receipts show in E7.6); E10.2 "Edit in Jira"; E10.3 "Advanced" disclosure (collapsed) holding the editable JQL field | Q10, Q11 | P3 | 0 (rows at footnote weight; the disclosure closed) | section "Issues", the group after E7.6 and before the limit | Advanced opens by itself only when the query cannot be shown as filters (OD-Q6) |

## Action table

| ID | Action | Scope | Tier | Treatment | Risk | Label | Disabled rule | Loading | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | Check the site, credential and query | S1 | primary | prominent system button (the window's only one), Return when a sign-in field is focused | safe | Check connection | enabled whenever fields are non-empty; with an empty required field it stays enabled and the result names the empty field (`ACT-17`); pressing it first saves an unsaved site or Jira URL draft, so it checks what the person typed | label becomes "Checking…" at the same width; E1 reads "Checking acme.atlassian.net…"; second press ignored; afterwards the line beside it reads only "Checked {time}" (F5) | trailing, last row of "Sign-in" |
| A2 | Fill the builder from a preset or a starred saved filter | S2 | secondary | system pop-up button (`Picker`, selection only); shows the preset or filter the builder matches, or "Custom" | reversible: the receipt names what it replaced, and "Put back query" restores it until the window closes | Start from | always enabled; its menu holds only choices: the saved filters' loading, failed and waiting states are one status line under the row, with "Try again" (A8) where it applies (F9) | the status line under the row reads "Loading saved filters…" when loading takes longer than one second | first row of "Issues" |
| A3 | Fill the builder from a pasted Jira link or JQL | S2 | secondary | the system `PasteButton` (reads the clipboard only when clicked; a user-originated paste, so it never raises a pasteboard access alert) | reversible: the receipt names what it replaced, and "Put back query" | Paste | always enabled: on macOS the system does not dim it for an empty clipboard (Apple). Its handler runs only with text (A40), so the row's footnote saying what to copy stays visible at all times; white-space-only text gets the "No text on the clipboard" receipt (`ACT-17`) | none (reads locally, never fetches the link) | trailing on the "From a Jira link or query" row |
| A4 | Open the Atlassian API token page | S3 | tertiary | link | safe | Get API token | Cloud only; hidden for Server | none | footnote under the token field |
| A5 | Open the current query in Jira's issue search | S3 | tertiary | link with the system "opens in browser" arrow | safe | Edit in Jira | enabled; with no valid site, pressing it says "Add your Jira site first." under the row | none | "Edit in Jira" row, in the Issues section's group of ways in from Jira |
| A6 | Stop using the saved filter | S3 | tertiary | borderless button on the saved-filter row | reversible: pick the filter again from "Start from" | Remove saved filter | shown only while a saved filter is in use | none (writes at once) | trailing on the saved-filter row |
| A7 | Put back the query as it was before the most recent replacement | S4 | overflow (exists only beside the receipt) | borderless button, 24 pt minimum hit area; accessibility label "Put back previous query" | safe | Put back query | shown from the first replacement (a preset, saved filter, paste, "Use My open issues" or an Advanced edit saved with Return, F8) in this window until the window closes, through later facet changes; each press restores the text from before the most recent remaining replacement, and the button goes when none remain (focus then moves to "Start from") | none (writes at once) | trailing in E7.6 |
| A8 | Reload a facet list or saved filter that failed | S4 | overflow (exists only in a failed or unreachable list) | bordered small button, 24 pt minimum hit area | safe | Try again | shown only when the list failed (server error) or the site could not be reached | the list returns to "Loading…" | inside the multi-select list, the saved-filter status line under "Start from", or the saved-filter row |
| A9 | Replace a query the filters cannot show with "My open issues" | S4 | overflow (exists only in that state) | borderless button on the "can't be shown as filters" row, 24 pt minimum hit area | reversible: the receipt names the replaced query in full, and "Put back query" | Use My open issues | shown only when the query cannot be shown as filters | none (writes at once; focus then moves to "Start from") | trailing on that row |

## Layout and state plan

**Target viewport or medium:** one `NSWindow` titled "JiraBar Settings", titled and closable only (minimize and zoom dimmed, per Apple's settings guidance), not resizable, width 500 pt, height to content up to the screen's visible height, then the form scrolls under the fixed status block. Grouped `Form`; the status block is not a form section: it is the form's `safeAreaBar(edge: .top)` (macOS 26), so it stays put while the form scrolls under it behind the system's hard scroll edge effect.
**Reading order and P0 placement:** status block (E1 to E3) → Jira site → Sign-in → Issues (facets, exception rows, receipt, the ways in from Jira, limit) → Refresh. Tab order follows it.
**Default disclosure:** all sections open; all nine facets visible (OD-Q9); Server-only and basic-auth fields appear only for their mode (existing behaviour). "Advanced" is collapsed every time Settings opens, except when the stored query cannot be shown as filters, when it opens expanded. Multi-select lists open in a popover on request. Exception rows (E7.5) and the receipt (E7.6) appear only when they apply.
**Responsive priority behavior:** fixed-width window; at the largest text size the form grows taller and scrolls, and the status block keeps its top position. Long selection summaries truncate in the middle of the row value with the full list as the accessibility value and tooltip.
**Data regions and freshness budgets:** the status block reads the same snapshot state as the compact window, including its freshness budget (`menu-bar-popover` `FreshnessPolicy`) and its precedence, with rate limited and unreadable responses as failure causes (F4); "Check connection" refreshes it. The facet lists and the save check run only for a trusted configuration: one unchanged since launch, or one a "Check connection" or a sync has succeeded with. They load when Settings opens with one, and after a successful check or sync following any change to it, never on the change itself. They live only while the window is open (P12).
**Commit and close:** the site, Jira URL and Advanced fields edit drafts that save on Return or when focus leaves the field (OD-Q15; the site fields also on "Check connection"); `windowShouldClose` marks the window closing before editing ends; Esc never closes the window; closing discards unsaved drafts and then runs the close refresh with the saved values, also for a saved configuration no check has succeeded with (OD-Q14).
**Required empty, loading, partial, stale, error, no-permission, and overflow behavior:** full table in `DESIGN.md` §3.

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
| "Find issues with: Filters / JQL" switch | deleted | raw JQL is never a peer mode (OD-Q6) |
| Fixed "Assigned to: You" row | deleted | Assigned to is a facet (OD-Q2) |
| Sort by filter | deleted | not among the owner's facets; the builder sorts newest updated first and keeps any other sort it reads (OD-Q11) |
| "Preview in Jira" | replaced | "Edit in Jira" (OD-Q5) |
| Match count in the query result and the check result | deleted | the owner declined a live count |
| "Replace your JQL query?" alert | deleted | a replacement applies at once with a receipt that names what it replaced, and "Put back query" (`ACT-18`) |
| Status categories loaded from Jira | not used | the Status choices are fixed by OD-Q2; `/statuscategory` (P24) is not needed unless A39 fails on Cloud |
| "Undo" label | replaced (revision 6) | "Put back query": names its object (`ACT-05`) and stays until the window closes |
| "Jira search" section header | deleted (revision 6) | its rows are the Issues section's group after the receipt, so every way of changing the query and every receipt share one section (`IA-02`) |
| "Updates" section header | replaced (revision 6) | "Refresh": "updated" now names only the issue field and the last update (`CONT-03`) |
| Sentence-style limit and interval rows | replaced (revision 6) | "Issue limit" and "Check every" (revision 7: "Refresh every") with trailing controls on the form's label column (`COMP-17`) |
| 0.5 s debounce on the site and Jira URL fields | replaced (revision 6) | they save on Return or when focus leaves the field, and nothing automatic is sent to an unchecked site (X3) |
| "More filters" disclosure (review F14) | declined by the owner (OD-Q9) | all nine facets stay visible; three groups of 3, 3 and 4 rows carry the density |
| Esc to close the window | deleted (revision 7) | Settings closes with ⌘W or the close button, as standard; Esc closed it on a half-typed address and sent the credential there (review F3, OD-Q14) |
| Saving the site and Advanced fields when focus leaves them | replaced (revision 7), restored (revision 8, OD-Q15) | they save on Return or when focus leaves them; `windowShouldClose` marks the window closing before AppKit ends editing, so the focus loss a close causes never saves (OD-Q14, AT-04) |
| The verdict beside "Check connection" ("Connected · 12:04") | replaced (revision 7) | "Checked 12:04": E1 alone gives the verdict (`IA-07`, review F5) |
| "Start over" label | replaced (revision 7) | "Use My open issues" names what it does (`ACT-05`, review F15) |
| Status and "Try again" items inside the "Start from" menu | moved (revision 7) | a `Picker` only selects; the saved filters' load states are a status line under the row (`COMP-12`, review F9) |
| Rate limited as its own precedence state (5) | replaced (revision 7) | a failure cause under failed past budget and failed within budget, as in the issue window's proposed order (review F4) |
| `info.circle` on the as-written row; the "No saved filters" line; "Opens this search in Jira." | deleted (revision 7) | the shared visual language: no decorative symbols, no permanent line for an empty list, no sentence that repeats its label (OD-V1) |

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
  S4 overflow "Put back query" safe
  S4 overflow "Try again" safe
  S4 overflow "Use My open issues" reversible
DELETED:    centered form with spacers - the grouped form is the system settings layout; icon-only Test result - replaced by a text judgment with a time; Preferences window title - macOS names this window App Name Settings; an empty query as a setup problem - an empty query runs My open issues (OD-Q7); Filters or JQL switch - raw JQL lives only under a collapsed Advanced disclosure (OD-Q6); fixed Assigned to You row - Assigned to is a facet (OD-Q2); Sort by filter - not an owner facet, the builder sorts newest updated first; Preview in Jira - replaced by Edit in Jira (OD-Q5); live match count - declined by the owner; Replace Query alert - a replacement applies with a receipt that names what it replaced, and Put back query; Undo label - replaced by Put back query, which names its object and stays until the window closes; Jira search section header - its rows join the Issues section after the filters; Updates section header - renamed Refresh, so updated names only the issue field and the last update; Esc to close the window - Settings closes with the standard close command or button and discards an edit not yet saved by Return or by leaving its field; verdict beside Check connection - that line shows only the time of the check, and the status line alone gives the verdict; Start over label - replaced by Use My open issues, which names what it does
ROLL:       exception-feed, overview-and-drill, status-first, bbc-ceefax-level-one, cns-ghj4ft77/0
```

## Principles Applied

### Choosing issues

- COMP-15 (presets before pickers): "Start from" is the first row of the Issues section; one choice sets every facet, so most people never touch a facet.
- IA-22 (three to five global filters): the owner keeps all nine facets visible (OD-Q9; the "More filters" disclosure is declined). Density is carried by grouping and spacing only: three system section groups under the one "Issues" header, "Start from" with Assigned to and Status (3 rows, what every preset sets), the three lists loaded from Jira (3 rows), Due with the three switches (4 rows), each within the 3 to 7 group size. The presets carry the short path.
- IA-02 (group by question and object): every way of changing the query (facets, paste, "Edit in Jira", Advanced) and every receipt for it share the Issues section, so a cause and its effect are never in different sections.
- IA-23 (active filters shown as content): every row's value names its selection ("Mobile App and 2 more", "Any priority"); "Start from" names the preset or saved filter the facets match, or "Custom"; a saved filter in use gets its own row with "Remove saved filter".
- IA-24 (deliberate defaults): the default state is "My open issues" and writes `""` (OD-Q3, OD-Q7, OD-S1).
- ACT-20 (toggles are state): Watching, Reported by me and Updated in the last 7 days are switches because each takes complete effect on flip (writes the query at once).
- CONT-06 (controls carry their consequences): "Next 7 days" carries "Includes overdue issues." (OD-Q8); the limit carries "“Needs you” checks only the issues shown."; the builder's footnote states its sort ("Newest updated first.").

### Replacing and recovering

- ACT-18 and ACT-19 (optimistic with undo; confirmation content): a preset, saved filter, paste, "Use My open issues" or an Advanced edit saved with Return applies at once; its receipt names what it replaced, by name when the replaced query was a preset or saved filter and in full otherwise ("Replaced your query: assignee = currentUser() OR reporter = currentUser() …", never cut), and "Put back query" stays until the window closes, through later facet changes.
- ACT-05 (verb plus object): "Put back query" replaces the object-less "Undo"; "Use My open issues" replaces "Start over" (four words, because its object is the owner's three-word preset name; a shorter label would hide which query it uses).
- STATE-03 (errors are actionable): a rejected token, unreachable site, invalid site, rejected query, failed list, unreachable list, a saved filter that is gone or cannot load, and another site's link each name the cause and the field or action that fixes it; one failure class per cause (a timeout is always "can't reach"). A Jira server error says there is nothing to change and that JiraBar tries again at the next refresh; a receipt Jira could not check says when it is checked again. Jira's own messages are shown, every one, for a rejected query (owner).
- STATE-01 (every state specified): the status block has one precedence that mirrors the issue window's, including refreshing and stale, with rate limited and unreadable responses as failure causes; "Not checked yet" lasts only until a check or sync is tried; "updated {age}" stays in every state except Not set up.
- HON-01 and HON-04 (outcome copy states what the system verifiably did): a change reads "Saved" until Jira answers; "Jira accepts this query." appears only after a successful check; the status block names only the query the last sync ran, and says "Your changes apply at the next refresh" until a sync runs the stored one (OD-Q13); "Raise the limit" appears only when the limit is what stopped the list.
- CONT-03 (one word per concept, shared with the issue window, OD-V1): "Updated {age}" is the fetch time; "Refresh" is the sync ("Refresh every", "Refreshing…"); "check" is only Jira's check of the settings ("Check connection", "Checked {time}"); "updated" elsewhere is the issue field the owner named.
- COMP-14 (no nested overlays): the multi-select popover opens nothing further; no alert sheets remain on this surface.

### Platform and access

- FORM-02 (no step is a dead end): closing the window is always available; values save as they change, except the site, Jira URL and Advanced drafts, which save on Return or on leaving the field and say "Not saved yet. Press Return or leave the field to save it." while edited (OD-Q15); the status block says what still blocks sync.
- FORM-03 (inputs look like inputs): native bordered text, secure and search fields in a grouped form.
- ACT-17 (never disable silently): "Check connection" and "Edit in Jira" stay enabled and explain on press (pressed while rate limited, "Check connection" sends nothing and E1 and E2 already say when JiraBar tries again); "Paste" is never dimmed on macOS, its footnote saying what to copy is always visible, and text that is only white space gets its own receipt.
- COMP-17 (alignment discipline): every row has a leading label and a trailing control, including "Issue limit" and "Refresh every".
- HIER-04 (encoding budget): E1 is `.title2` (17 pt) against the 13 pt body and bold 13 pt section headers, so its size step is real on macOS, where `.headline` is the body size.
- COMP-19 (native controls wear the theme): system controls only (segmented control, pop-up buttons, switches, popovers, `PasteButton`, `DisclosureGroup`); the fixed status block is a `safeAreaBar` with the system's hard scroll edge effect; no custom field chrome, no hand-made glass.
- A11Y-06, A11Y-07, A11Y-08 and A11Y-11: every borderless trailing button has a 24 pt minimum hit area; every control is reachable in reading order, and focus moves to "Start from" when the focused control removes itself; list loads, failures, receipts, Jira's check, the "needs a filter" row, Limit invalid, Keychain write failed, Site invalid and "Not saved" are announced once each; E1 is h1 and the section headers h2; "Put back query" reads "Put back previous query".
- HON-01 and X3: a half-typed address is never saved by a close (discarded on close because the window marks itself closing before editing ends; no Esc-to-close; OD-Q15), and every refresh reads saved values only; while Settings is open, no automatic credentialed request (facet lists, identity probe, save check, timer refresh) goes to a changed configuration until "Check connection" or a sync has succeeded with it; closing Settings refreshes the saved configuration (OD-Q14).
- MODE-09 and MODE-10: native settings conventions own the window; the dealt direction lands as the fixed status header and the explicit receipt lines.
- HON-01: the Keychain note states only P14 facts; list behaviour states only P21 to P27 facts.

### Shared visual language (OD-V1)

- One anchor: E1 is the only `.title2` line and "Check connection" the only prominent button; nothing else is larger than the body.
- Whitespace, not boxes: the only containers are the grouped form's system section groups; exception rows and receipts are plain lines; no custom outlines, backgrounds or nested cards.
- Headers: "Jira site", "Sign-in", "Issues", "Refresh", sentence case, bold system header, no count (E2's count is the only count), no icon, no all caps.
- Rows: one line per facet and setting; `.secondary` text only for times, causes and explanations that change a row's meaning.
- Colour: `.red` only for errors (action-needed E1 symbols, inline field errors, Jira's rejection, "needs a filter"); `.secondary` symbols for every other state; accent only on "Check connection" and selection; no green.
- Materials: native controls and system materials only; the status block's fallback is the system bar material, never an opaque custom colour; no Things branding.
- Density: the nine facets stay visible (OD-Q9) and JQL stays under Advanced (OD-Q6); density is re-checked only through grouping and spacing (`DESIGN.md` §2.2, §2.7).

## Structure exit

- [x] Every zone answers ranked questions and has 3 to 7 distinct elements.
- [x] Exactly one P0 and three to five P1 elements are declared.
- [x] P4 chrome is explicitly demoted.
- [x] Every action has scope, tier, risk, and state behavior.
- [x] Contract is valid in its wrapper or sidecar form.
