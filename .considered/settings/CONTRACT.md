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
