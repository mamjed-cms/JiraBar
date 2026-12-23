/*
CONSIDERED-CONTRACT v1
THESIS:     The window opens on a one-line verdict and the issue that needs you first, already expanded in place at the top of a calm list; it refuses the flat alphabetical menu where urgent and ordinary issues look the same.
DECISION:   The developer decides which open issue to pick up next, or that nothing needs them, within a few seconds of a glance; being wrong costs a focus-breaking trip to Jira or starting the wrong work while a due issue waits.
MODE:       operate
QUESTIONS:
  Q1 [P0] Which issue needs me first? -> A
  Q2 [P1] Do I need to look right now? -> A
  Q3 [P1] Is this current enough to trust? -> A
  Q4 [P1] What else is on my plate, by stage? -> B
  Q5 [P1] Where is the issue someone just mentioned? -> B
  Q6 [P2] Why does it need me? -> A
  Q7 [P2] Can I move it on from here? -> A
  Q8 [P2] What changed since I last looked? -> B
  Q9 [P3] Am I seeing everything my query matches? -> B
ZONES:
  A "What needs me now" :: Q1,Q2,Q3,Q6,Q7 :: E1,E2,E3,E6,E7,E10
  B "Everything on my plate" :: Q4,Q5,Q8,Q9 :: E4,E5,E8,E9
HIERARCHY:
  P0 E1 - the issue that needs you first, expanded in place under the anchor, answers which issue first and why and carries the open action, so the status item, anchor, list and find all lead to it
  P1 E2, E3, E4, E5, E10
  P2 E6, E7, E8
  P3 E9
  P4 chrome: attention-line button, settings and more menu, update notice, secondary-click menu
ACTIONS:
  S1 primary "Open in Jira" safe
  S1 tertiary "Refresh now" safe
  S1 tertiary "Open Settings" safe
  S1 overflow "Find" safe
  S1 overflow "Open search results" safe
  S1 overflow "Create issue" safe
  S1 overflow "JiraBar Help" safe
  S1 overflow "About JiraBar" safe
  S1 overflow "Quit JiraBar" reversible
  S3 secondary "Move to status" reversible
  S4 overflow "Open in Jira" safe
  S4 overflow "Move to status" reversible
DELETED:    alphabetical status grouping - workflow stage order is the domain order; summary cut at 50 characters with a hover-only tooltip - hover-only information is banned, and the expanded row shows two summary lines with the full text in its accessibility label; Transition to header item - the Move control names its purpose; transition success notification while the window is open - the result shows in place; top-level Open Search results - it is the failure path of the job and moves to overflow; issue description and comments - each would need a request per issue; copy key or link - no evidence supports it; fixed detail panel above the list - the selected row expands in place (owner decision OD-V1); find field at rest - typing or Command-F opens it in the anchor's place (OD-V2); issue key on collapsed rows - it shows in the expanded row and in find results (OD-V3); reason label on rows - the trailing due and the priority mark carry it; sync rail and command rail - one header holds the freshness line, the anchor and one gear menu; capped qualifier on the Needs you header - the anchor says at least and the freshness line and notice say capped
ROLL:       object-dossier, master-detail-split, exception-first, bloomberg-terminal-1990s, cns-94nz884v/0
*/

import SwiftUI

/// The issue window (§2.2): the list with the fixed header in its top safe-area bar, then the footnote
/// row and the update notice, which is always the last row, outside the scroll area (C4). Hosted by the
/// popover and by the reopen panel alike (§2.1), on the system material only. The height is set when
/// the window opens and held while it is open.
struct PopoverRootView<Model: PopoverModel>: View {
    @Bindable var model: Model

    var body: some View {
        let summary = model.summary
        VStack(spacing: 0) {
            IssueListView(model: model)
            if let footnote = model.notice ?? summary.fixtureLabel {
                Text(footnote)
                    .font(DesignTokens.TypeRole.notice)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, DesignTokens.Layout.textLeading)
                    .padding(.trailing, DesignTokens.Layout.contentInset)
                    .padding(.vertical, DesignTokens.Space.xs)
            }
            if summary.hasUpdate, let url = model.releaseURL {
                UpdateNoticeRow(url: url, perform: model.perform)
            }
        }
        .frame(width: DesignTokens.Layout.width, height: model.contentHeight)
    }
}
