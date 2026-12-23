/*
CONSIDERED-CONTRACT v1
THESIS:     The window opens on the one issue that needs you as a complete case beside the list it came from; it refuses the flat alphabetical menu where urgent and ordinary issues look the same.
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
  A "What needs me now" :: Q1,Q2,Q3,Q6,Q7 :: E1,E2,E3,E6,E7
  B "Everything on my plate" :: Q4,Q5,Q8,Q9 :: E4,E5,E8,E9
HIERARCHY:
  P0 E1 - the selected-issue detail answers which issue first and why, and carries the open action, so the status item, list and find field all lead to it
  P1 E2, E3, E4, E5
  P2 E6, E7, E8
  P3 E9
  P4 chrome: refresh button, settings button, more menu, update notice, secondary-click menu
ACTIONS:
  S1 primary "Open in Jira" safe
  S1 tertiary "Refresh now" safe
  S1 tertiary "Open Settings" safe
  S1 overflow "Open search results" safe
  S1 overflow "Create issue" safe
  S1 overflow "JiraBar Help" safe
  S1 overflow "About JiraBar" safe
  S1 overflow "Quit JiraBar" reversible
  S3 secondary "Move to status" reversible
  S4 overflow "Open in Jira" safe
  S4 overflow "Move to status" reversible
DELETED:    alphabetical status grouping - workflow stage order is the domain order; summary cut at 50 characters with a hover-only tooltip - hover-only information is banned, and the detail shows up to three lines with the full text in its accessibility label; Transition to header item - the Move control names its purpose; transition success notification while the window is open - the result shows in place; top-level Open Search results - it is the failure path of the job and moves to overflow; issue description and comments - each would need a request per issue; copy key or link - no evidence supports it
ROLL:       object-dossier, master-detail-split, exception-first, bloomberg-terminal-1990s, cns-94nz884v/0
*/

import SwiftUI

/// The issue window: sync rail, the fixed-height selected-issue detail, then find and the list with the
/// command rail. Hosted by the popover and by the reopen panel alike (§2.1). The height is set when
/// the window opens and held while it is open.
struct PopoverRootView<Model: PopoverModel>: View {
    @Bindable var model: Model

    var body: some View {
        let summary = model.summary
        VStack(spacing: 0) {
            if let rail = summary.rail {
                SyncRail(rail: rail, perform: model.perform)
                Divider()
            }
            IssueDetailView(model: model, detail: summary.detail)
            Divider()
            if summary.showsList {
                FindField(text: $model.findText, anchors: model.anchors)
                    .padding(.horizontal, DesignTokens.Space.m)
                    .padding(.vertical, DesignTokens.Space.s)
                IssueListView(model: model)
            } else {
                Spacer(minLength: 0)
                CommandRail(model: model)
            }
        }
        .frame(width: DesignTokens.Layout.width, height: model.contentHeight)
        .overlay(alignment: .bottom) {
            if let notice = model.notice {
                NoticeRow(text: notice)
            }
        }
    }
}

/// A brief, non-modal notice at the window's foot: the rail's footnote style on the window material,
/// divided from the content like the rails above it.
private struct NoticeRow: View {
    let text: String

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            Text(text)
                .font(DesignTokens.TypeRole.rail)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, DesignTokens.Space.m)
                .padding(.vertical, DesignTokens.Space.s)
        }
        .background(.regularMaterial)
    }
}
