import SwiftUI

/// E1, fixed height: the line budget is reserved by `DetailLineBudget`, and the selected issue, a
/// statement or the loading placeholder renders top-aligned inside it. Only this block cross-fades
/// when the selection changes (150 ms; immediate with Reduce Motion).
struct IssueDetailView<Model: PopoverModel>: View {
    let model: Model
    let detail: DetailContent
    let selection: RowID?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var identity: String {
        switch detail {
        case .issue(let issue): "issue:\(issue.key)"
        case .statement(let statement): "statement:\(statement.kind):\(statement.title)"
        case .placeholder: "placeholder"
        }
    }

    var body: some View {
        DetailLineBudget()
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    DetailContentView(model: model, detail: detail)
                        .id(identity)
                        .transition(.opacity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .animation(reduceMotion ? nil : DesignTokens.Motion.detailFade, value: identity)
            }
            .padding(DesignTokens.Space.m)
    }
}

private struct DetailContentView<Model: PopoverModel>: View {
    let model: Model
    let detail: DetailContent

    var body: some View {
        switch detail {
        case .issue(let issue):
            IssueDetailContent(model: model, issue: issue)
        case .statement(let statement):
            DetailStatementView(statement: statement, perform: model.perform)
        case .placeholder:
            DetailPlaceholder()
        }
    }
}

/// The selected issue as a complete case: why, what, where it stands, the facts, then Open in Jira.
private struct IssueDetailContent<Model: PopoverModel>: View {
    let model: Model
    let issue: IssueDetail

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.s) {
            VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
                ReasonLine(text: issue.reasonLine, symbol: issue.reasonSymbol, isAlert: issue.reasonSymbolIsAlert)
                Text(issue.summary)
                    .font(DesignTokens.TypeRole.detailSummary)
                    .lineLimit(DesignTokens.Layout.summaryLines, reservesSpace: true)
                    .truncationMode(.tail)
                    .accessibilityLabel(issue.summary)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityHeading(.h1)
            }
            VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
                StatusLine(model: model, issue: issue)
                if let message = issue.inlineMessage {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(message.text)
                            .lineLimit(2)
                        if let detail = message.detailText {
                            Text(detail)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .font(DesignTokens.TypeRole.callout)
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(issue.factsLine)
                        .font(DesignTokens.TypeRole.callout)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .truncationMode(.tail)
                    MetadataLine(metadata: issue.metadata)
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: DesignTokens.Space.s) {
                Spacer(minLength: 0)
                if let button = issue.inlineMessage?.button {
                    StatementButtonView(button: button, perform: model.perform)
                }
                Button(PopoverCopy.openInJira, action: openInJira)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: PopoverCopy.openInJira, openInJira)
        .accessibilityActions {
            ForEach(issue.moveEnabled ? issue.transitions : []) { transition in
                Button("Move to \(transition.targetStatus ?? transition.name)") {
                    model.chooseTransition(transition, forIssue: issue.key)
                }
            }
        }
    }

    private func openInJira() {
        model.perform(.route(.issue(key: issue.key)))
    }
}

/// E6 and E8: every reason, strongest first, then the marker word; the overdue symbol is the only red.
private struct ReasonLine: View {
    let text: String?
    let symbol: String?
    let isAlert: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
            if let symbol {
                Image(systemName: symbol)
                    .foregroundStyle(isAlert ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
                    .accessibilityHidden(true)
            }
            Text(text ?? " ")
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .font(DesignTokens.TypeRole.reasonLine)
        .accessibilityHidden(text == nil)
    }
}

/// Stage symbol and status name, then E7 Move (absent when Jira offers no transitions) and the
/// transient "Moved to {status}" footnote.
private struct StatusLine<Model: PopoverModel>: View {
    let model: Model
    let issue: IssueDetail

    var body: some View {
        HStack(alignment: .center, spacing: DesignTokens.Space.xs) {
            StageSymbol(stage: issue.stage, isPending: issue.isMovePending)
            Text(issue.statusText)
                .font(DesignTokens.TypeRole.callout)
                .lineLimit(1)
                .truncationMode(.tail)
            if issue.showsMoveButton {
                MoveButton(model: model, isEnabled: issue.moveEnabled)
                    .padding(.leading, DesignTokens.Space.xs)
            }
            if let footnote = issue.moveFootnote {
                Text(footnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }
}

/// Key in the row key style beside the owner-restored `hash` icon, then the `project` icon with the
/// assignee, the type and the project.
private struct MetadataLine: View {
    let metadata: IssueMetadata

    var body: some View {
        HStack(spacing: DesignTokens.Space.xs) {
            MetadataIcon(name: "hash")
            Text(metadata.key)
                .font(DesignTokens.TypeRole.key)
            Text(verbatim: "·")
            MetadataIcon(name: "project")
            Text(metadata.assignee)
            Text(verbatim: "·")
            Text(metadata.typeName)
            Text(verbatim: "·")
            Text(metadata.projectName)
        }
        .font(DesignTokens.TypeRole.callout)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .truncationMode(.tail)
        .accessibilityElement(children: .combine)
    }
}

private struct MetadataIcon: View {
    let name: String

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: DesignTokens.Layout.metadataIcon, height: DesignTokens.Layout.metadataIcon)
            .accessibilityHidden(true)
    }
}

/// Loading without cache: static redacted lines, no shimmer.
private struct DetailPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
            Text(verbatim: "Loading the first issue that needs you")
                .font(DesignTokens.TypeRole.detailSummary)
            Text(verbatim: "In Progress · Due Mon, Dec 21")
                .font(DesignTokens.TypeRole.callout)
            Text(verbatim: "ABC-000 · Assignee · Task · Project")
                .font(DesignTokens.TypeRole.callout)
        }
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}
