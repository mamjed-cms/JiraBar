# Jobs

Captured by `jobs`. Product-level: one file serves every surface. Every claim about people cites an `E#` row. Protocol: `references/jobs.md` (considered skill).

**Status:** ready
**Record:** hypothesis
**Form:** full
**Context:** market
**Updated:** 2026-12-22
**Evidence checked:** owner jobs interview, 2026-12-22 (seven questions plus a ranking step); owner decision interview, 2026-12-22 (answers to RQ3 and RQ4, row E9). No transcripts, tickets, analytics, or survey.
**Revisit log:** 2026-12-22, owner answered RQ3 and RQ4 (E9 added; RQ3, RQ4, O7 and the changes split updated; no job added, changed or retired).
**jobs-score:** 6/12

Revisit by: 2027-02-22
Revisit when:
- new research is supplied
- a `Wrong if:` observation is seen
- the fixtures prototype or the first vertical slice has been used by the owner for one week
- the owner answers RQ1, RQ2, RQ5 or RQ6

Re-running `jobs` diffs against this record, keeps every id stable, marks a replaced job `status: retired` with a dated reason (never deleted, never renumbered), and lists each `FRAME.md` decision that cites a changed job.

## Evidence ledger

Every row is the owner's answer to one interview question. The owner selected from options whose wording the agent drafted, so no row is verbatim owner speech: each is `elicited (owner)` and labelled `paraphrase (agent-drafted option, owner-selected)`. Nothing here is observed. Options the owner did not select are recorded because the gaps matter.

| ID | Source | Locator | Performer | Verbatim or observation | Status |
| --- | --- | --- | --- | --- | --- |
| E1 | owner jobs interview | owner interview Q1 | developer (owner) | Need comes up between tasks (glancing at what is assigned or changed before picking the next); after a ping (someone mentions an issue in Slack or a meeting, find and open it fast); at start of day or standup (review open issues by status). Not selected: mid-focus quick status update. | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E2 | owner jobs interview | owner interview Q2 | developer (owner) | Struggles: the Jira web app is slow and heavy and breaks focus for a five-second check; changes (new assignments, status changes) go unnoticed until pinged; cannot see what needs attention now versus what is merely open; a status change takes several clicks. | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E3 | owner jobs interview | owner interview Q3 | developer (owner) | Today instead: email and Slack notifications; or nothing (check only when asked). Not selected: a pinned browser tab, another app. | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E4 | owner jobs interview | owner interview Q4 | developer (owner) | Done looks like: know the next issue without opening the browser; never surprised (notice a new or changed issue soon); find any issue by key or name in seconds. Not selected: move work in two clicks. | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E5 | owner jobs interview | owner interview Q5 | developer (owner) | Worries: trusting it with a token; noise (another icon plus notifications); stale or wrong data (not trusting the count, so checking the browser anyway). Not selected: setup effort before value. | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E6 | owner jobs interview | owner interview Q6 | developer (owner) | Who else: just me; a personal tool, self-chosen. | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E7 | owner jobs interview | owner interview Q7 | developer (owner) | Wrong if: they mute or quit it (noisy); notifications win (email and Slack already cover it); they still open the browser (glance in the menu bar but act in Jira). | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E8 | owner jobs interview | owner interview ranking step | developer (owner) | Owner ranked the main job (coming out of a task or focus block, see which issues need them now, pick up the right work without opening Jira), kept two related jobs (find any issue fast; move work forward), and dropped two candidates (notice changes quietly; report my day). | elicited (owner), paraphrase (agent-drafted option, owner-selected) |
| E9 | owner decision interview | owner decision interview 2026-12-22, RQ3 and RQ4 | developer (owner) | "Needs me now" means: assigned to me, not done, and overdue, due within the next 2 days, or High or Highest priority (or equivalent). New and changed issues: mark them passively inside the compact surface only; no notifications and no status-item change. | elicited (owner), paraphrase (decision summary relayed to the agent; wording not verified as verbatim) |

**Divergent evidence:**
- E2 (changes go unnoticed) and E4 (never surprised) name missing changes as a struggle and a done criterion, while E8 drops the "notice changes quietly" job. Recorded as a split; RQ4 resolves it. `frame` must not design it in or out silently. Resolved 2026-12-22 by E9: passive markers inside the compact surface only, never a notification or a status-item change. The dropped job stays dropped.
- E2 (a status change takes several clicks) supports the kept related job "move work forward" (E8), while E4 does not select "move work in two clicks" as a done criterion. Transitions matter, but less than choosing the next issue.
- E3 (notifications are today's alternative) and E7 (notifications winning would prove this wrong) sit beside E5 (noise is a worry): any change signal must not become another notification stream.

**Missing from the evidence:** any observed behaviour; any second performer (teammates, a lead); how often the need arises; observed use of the signals the owner named as "needs me now" (E9 is elicited, not observed); what the owner's JQL returns; Server/Data Center use (the owner's instance type is not recorded).

## Jobs gate

Each dimension is 0, 1, or 2. Total out of 12. Every dimension is supported only by `elicited (owner)` rows, so each caps at 1.

| # | Dimension | 0 | 1 | 2 | Score | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| JG1 | Performer named | "users" | a role | role, context of use, chose or assigned | 1 | E1, E6 (role, context and self-chosen are stated, but elicited only) |
| JG2 | Main job stated | none, or names a solution | verb and object, wrong altitude | verb, object, clarifier; solution-free; passes the altitude test | 1 | E8 (passes the altitude test, but elicited only) |
| JG3 | Evidence observed | none, or synthetic only | reported or one source | observed or measured from at least three distinct performers or sources | 1 | E1 to E9, one source |
| JG4 | Map covered | none | some stages | every stage has a step; break stage named with evidence | 1 | E1, E2, E4, E5 (Prepare has no evidenced step) |
| JG5 | Outcomes measurable | none | adjectives | direction, metric, object; each cites E# | 1 | O1 to O7 have direction, metric, object and E#, but elicited only |
| JG6 | Alternatives known | none | one named | workaround, doing nothing, competing set, with forces | 1 | E3, E2, E7 |

**Total:** 6 / 12 (written by `jobs lint --fix-total`)
**Gate:** hypothesis record written

## Validation questions (hypothesis records)

| ID | Gap | Gap type | Recommended answer | What it unblocks |
| --- | --- | --- | --- | --- |
| RQ1 | Does the performer actually choose the next issue from the compact surface without opening the browser? | probe | Yes, once the "needs you" group is shown first; check with one week of the vertical slice, counting browser opens that happen to decide rather than to work. | Confirms J1 and its `Wrong if:`; moves O1 and O2 toward measured. |
| RQ2 | What does the owner's stored JQL return: only issues assigned to them, and which statuses? | desk | Assigned to the current user, not done. Read the `jql` default on the owner's machine before the vertical slice. | Whether "Needs you" may treat every row as the performer's own (PRODUCT A1). |
| RQ3 | Which Jira signals make an issue "need me now": due or overdue, top priority, changed since last look, newly assigned, or already in progress? | probe | Due within a day or overdue, highest two priorities, and newly assigned; in-progress items stay in their stage group. Test with the fixtures prototype. Answered 2026-12-22 (E9): assigned to me, not done, and overdue, due within the next 2 days, or High or Highest (or equivalent); newly assigned and in progress are not signals. The fixtures probe still checks it. | The ranking rule in the popover and the fields added to the search. |
| RQ4 | Should new or changed issues be marked in the compact surface (no notifications, no status-item change), or not marked at all? | interview | Mark them passively inside the popover only; never notify and never change the status item for them. Answered 2026-12-22 (E9): as recommended. | Resolves the E2/E4 versus E8 split; O7 stays contested until answered. |
| RQ5 | How long is the gap between glances, and how often does a refresh change the set? | task | Unknown; log refresh diffs locally for one week of the slice. | Whether the default refresh rate and the stale threshold fit the use moment. |
| RQ6 | After a ping, does the performer reach the issue through the compact surface or through the Slack or email link? | probe | Through the link when one exists; by key in the compact surface when only a key or title was said. | Keeps or demotes the find-by-key field (related job J1-R1). |

## Performers

| ID | Performer | Context of use | Chose or assigned | Evidence |
| --- | --- | --- | --- | --- |
| J1 | developer who works Jira issues (the owner) | at a Mac between tasks, after a ping, and at start of day; menu bar always visible | chose (personal tool) | E1, E6 |

One map per performer. No second performer is evidenced.

## Main job (J1)

**Statement:** choose which open issue to work on next, between focus blocks
**Job story:** When I come out of a task or focus block, I want to see which of my issues needs me now, so I can pick up the right work without opening Jira.
**Functional:** know which issue needs attention now and what to do next, without leaving the current context.
**Social:** none evidenced beyond responding to teammates who mention an issue (E1); estimate.
**Emotional:** avoid breaking focus for a short check; trust that what is shown is current (E2, E5).
**Status:** active
**Wrong if:** the performer still opens Jira in the browser to decide what to work on next.
**Confidence:** assumed
**Context sentence:** When a focus block ends, the developer needs to choose the next issue, so they can resume work without opening Jira (E1, E8).
**Altitude check:** right because a performer could name the last time a focus block ended and say whether picking the next issue went well; it names no screen or step.
**Evidence:** E1, E2, E4, E7, E8

## Related job (J1-R1)

**Statement:** find and open an issue someone mentioned, within seconds
**Job story:** When someone mentions an issue, I want to find and open it in seconds, so I can respond without hunting through Jira.
**Status:** active
**Wrong if:** the performer reaches mentioned issues through the Slack or email link instead, and never by key or title from the menu bar.
**Confidence:** assumed
**Evidence:** E1, E4, E8

## Related job (J1-R2)

**Statement:** move an issue to its next workflow status after finishing work
**Job story:** When I finish work, I want to change an issue's status in a couple of clicks. (No "so I can" clause was supplied; an outcome is not inferred.)
**Status:** active
**Wrong if:** offered transitions go unused while the performer keeps changing status in the browser.
**Confidence:** assumed
**Evidence:** E2, E8 (E4 did not select it as a done criterion)

## Dropped candidates

Owner-dropped at the ranking step (E8), 2026-12-22. Kept for the record; no surface may design for them without a revisit.

| Candidate | Owner decision | Note |
| --- | --- | --- |
| Notice changes, quietly | dropped or deferred | In tension with E2 and E4; see RQ4. RQ4 answered by E9: passive in-window markers only, no notifications; the job stays dropped. |
| Report my day | dropped or deferred | No other row supports it. |

## Dimensions

| Dimension | Statement | Evidence | Status |
| --- | --- | --- | --- |
| Functional | Choose the next issue from what needs attention now, without the browser. | E4, E8 | reported |
| Emotional | Avoid a focus break for a short check; trust that the data is current. | E2, E5 | reported |
| Social | Respond to a teammate's mention without delay. | E1 | estimate |

Emotional and social rows shape structure. They are never the source of a rendered claim.

## Anti-needs

| ID | Anti-need | Evidence |
| --- | --- | --- |
| X1 | Noise on routine updates: repeated notifications, or a menu bar item that draws attention when nothing needs the performer. | E5, E7 |
| X2 | Data shown as current when it is not; a count that cannot be trusted. | E5 |
| X3 | Credentials stored, shown, or sent anywhere except the Keychain and the configured Jira host. | E5 |

## Job map (J1)

| Stage | Steps (performer actions, not screens) | Current workaround | Breaks today | Evidence |
| --- | --- | --- | --- | --- |
| Define | notice a focus block has ended, a ping arrived, or the day is starting | none | no | E1 |
| Locate | gather the open issues and see which need attention now | open Jira in the browser; read email or Slack notifications | yes | E2, E3 |
| Prepare | no step evidenced | none | no | none |
| Confirm | judge whether the list and count are current before trusting them | open the browser to check | yes | E5 |
| Execute | pick the next issue and open it | open Jira in the browser | yes | E4, E7 |
| Monitor | notice new or changed issues between glances | email and Slack notifications, or nothing | yes (contested) | E2, E3, E4, E8 |
| Modify | change an issue's status when its state changes | several clicks in the browser | yes | E2 |
| Conclude | move the finished issue on | several clicks in the browser | yes | E2, E8 |

**Break stage:** Locate because E2 names "cannot see what needs attention now versus merely open" and a slow web app, and E7 names opening the browser as the failure. Confirm is the second break (E5).

## Outcomes (J1)

| ID | Stage | Outcome | Evidence | Status | Measure | Rank |
| --- | --- | --- | --- | --- | --- | --- |
| O1 | Locate | Minimize the time to identify which open issue needs attention now after a focus block | E1, E2, E4 | elicited (owner) | time from compact surface open to the first issue opened (local signpost) | 1 |
| O2 | Execute | Minimize the likelihood of opening the browser to decide what to work on next | E4, E7 | elicited (owner) | count of "open search in browser" per compact surface open; owner self-report of browser checks | 2 |
| O3 | Confirm | Minimize the likelihood of acting on out-of-date issue data without knowing its age | E5 | elicited (owner) | renders of cached data without a visible age (acceptance test, target zero) | 3 |
| O4 | Locate | Minimize the time to open a mentioned issue by its key or title words | E1, E4 | elicited (owner) | time from compact surface open to issue opened via find (local signpost) | 4 |
| O5 | Monitor | Minimize the count of interruptions caused by routine refreshes | E5, E7 | elicited (owner) | notifications posted per day on background refresh; status item changes per day | 5 |
| O6 | Conclude | Minimize the number of steps to change an issue's workflow status | E2 | elicited (owner) | clicks or key presses from compact surface open to transition success | 6 |
| O7 | Monitor | Minimize the likelihood that a new or changed issue goes unnoticed until someone pings | E2, E4, E9 | elicited (owner), contested by E8; split resolved by E9 (passive in-window marker only) | issues first seen in the compact surface before a ping (owner self-report) | 7 |

**Rank method:** `rank: estimate` (evidence strength and break-stage severity; all rows are elicited from one source)

## Forces

| ID | Force | Statement | Evidence |
| --- | --- | --- | --- |
| F1 | push | The Jira web app is slow and heavy for a short check and breaks focus. | E2 |
| F2 | push | What needs attention now is indistinguishable from what is merely open. | E2 |
| F3 | pull | Know the next issue and reach any issue by key or title without the browser. | E4 |
| F4 | anxiety | Trusting a menu bar item with a Jira token. | E5 |
| F5 | anxiety | Another icon and more notifications. | E5 |
| F6 | anxiety | Stale or wrong data, so the browser gets checked anyway. | E5 |
| F7 | habit | Email and Slack notifications already deliver changes and links. | E3, E7 |
| F8 | habit | Checking only when asked. | E3 |

## Alternatives

| ID | Alternative | Hire moment or use moment | Why it wins today | Why it fails | Evidence |
| --- | --- | --- | --- | --- | --- |
| C1 | doing nothing (check only when asked) | use moment | costs nothing between tasks | changes go unnoticed until a ping; next issue unclear | E2, E3 |
| C2 | email and Slack notifications | use moment | already arrive, often with a link | do not say what needs attention now; add noise | E3, E5, E7 |
| C3 | opening Jira in the browser | use moment | complete and authoritative | slow and heavy for a five-second check | E2, E7 |

Hire moment: the performer installed and configured the menu bar client themselves (E6). Use moment: each glance between tasks, after a ping, or at start of day (E1). Winning the hire and losing the use shows as E7: muted, quit, or bypassed for the browser.

## Scope ledger

| Candidate or feature | Serves | Or |
| --- | --- | --- |
| Status item that stays quiet unless something needs the performer | O5, O1 | |
| Compact surface: "needs you" group first | O1, O2 | |
| Visible data age and sync state | O3 | |
| Find by key or title words | O4 | |
| Transition an issue from its row | O6 | |
| Passive marker for new or changed issues | O7 | contested by E8; RQ4 answered by E9: passive, in the compact surface only |
| Settings window | | `not job-driven`: required to connect; answers F4 by keeping secrets in the Keychain |
| About window | | `not job-driven`: attribution and support links; moves behind the secondary menu |
| Change notifications | O7 | deferred: owner dropped the job (E8), X1 |
| Widget | | `not job-driven`: no evidence of a desktop or Notification Center glance; deferred |
| Live Activity | | `not job-driven`: no bounded event in this job; not applicable on the menu bar |
| Daily report | | dropped by owner (E8) |
| Create issue in browser | | `not job-driven`: existing utility, kept as chrome |

## Surface candidates

| Surface id | Performer | Stage | Top outcomes | Likely mode | Hire or use | Why before the others | Next |
| --- | --- | --- | --- | --- | --- | --- | --- |
| menu-bar-popover | J1 | Locate, Confirm, Execute | O1, O2, O3, O4, O5, O6 | operate | use | the break stage happens here on every glance | next |
| settings | J1 | hire (setup) | O3, O5 | operate | hire | required before any value; carries the token anxiety F4 | second |
| widget | J1 | Locate | none evidenced | operate | use | no evidence; deferred | deferred |

## Assumptions

| ID | Assumption | Impact | Validation path |
| --- | --- | --- | --- |
| A3 | The owner is the only performer; no teammate or lead uses or configures this client. | A second performer would need a separate map. | E6 already states it; revisit if the client is shared. |
| A4 | Every gate dimension is capped at 1 by elicited-only evidence; no dimension is 0. | A 0 would need carrying as an accepted risk. | Re-score after RQ1 probe data. |

## Blocking facts

None.
