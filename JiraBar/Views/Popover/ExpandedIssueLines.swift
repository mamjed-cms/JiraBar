import SwiftUI

/// E1's four fixed lines under the selected row (§2.2 order 5, OD-V1), indented to the summary's
/// leading edge, with no background, card or border: status and Move with the marker word; the reason
/// in words; the change time; metadata and "Open in Jira". A held move failure replaces lines 2 and 3,
/// so the expansion never grows. A separate, non-selectable list row, so the highlight covers only
/// the row line.
struct ExpandedIssueLines<Model: PopoverModel>: View {
    let model: Model
    let expansion: Expansion

    var body: some View {
        Group {
            switch expansion {
            case .issue(let issue): IssueLines(model: model, issue: issue)
            case .unlistedKey(let key, let line): KeyLines(model: model, key: key, line: line)
            }
        }
        .font(DesignTokens.TypeRole.callout)
        .padding(.leading, DesignTokens.Layout.contentInset + DesignTokens.Layout.expansionIndent)
        .padding(.trailing, DesignTokens.Layout.contentInset)
        .padding(.bottom, DesignTokens.Space.s)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct IssueLines<Model: PopoverModel>: View {
    let model: Model
    let issue: ExpandedIssue

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.s) {
                Text(issue.statusText)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: issue.isMovePending ? nil : DesignTokens.Layout.statusNameMax, alignment: .leading)
                    .fixedSize(horizontal: issue.isMovePending, vertical: false)
                if issue.showsMove {
                    MoveButton(model: model, isEnabled: issue.moveEnabled)
                }
                Spacer(minLength: 0)
                if let word = issue.trailingWord {
                    Text(word)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            if let message = issue.inlineMessage {
                failureText(message)
                    .lineLimit(2, reservesSpace: true)
                    .truncationMode(.tail)
                    .accessibilityLabel([message.text, message.detailText].compactMap(\.self).joined(separator: " "))
            } else {
                Text(issue.reasonLine)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(issue.changedLine)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            HStack(alignment: .center, spacing: DesignTokens.Space.s) {
                MetadataLine(metadata: issue.metadata)
                Spacer(minLength: 0)
                Button(PopoverCopy.openInJira, action: openInJira)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func failureText(_ message: InlineMessage) -> Text {
        guard let detail = message.detailText else { return Text(message.text) }
        return Text("\(message.text) \(Text(detail).foregroundStyle(.secondary))")
    }

    private func openInJira() {
        model.perform(.route(.issue(key: issue.key)))
    }
}

/// The "Open {KEY} in Jira" row, expanded: why it is not listed, and "Open in Jira".
private struct KeyLines<Model: PopoverModel>: View {
    let model: Model
    let key: String
    let line: String

    var body: some View {
        HStack(alignment: .center, spacing: DesignTokens.Space.s) {
            Text(line)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Spacer(minLength: 0)
            Button(PopoverCopy.openInJira) { model.perform(.route(.issue(key: key))) }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
    }
}

/// The `hash` icon and key in the monospaced key style, then the `project` icon with the assignee, the
/// type and the project (owner-restored icons, template-rendered).
private struct MetadataLine: View {
    let metadata: IssueMetadata

    var body: some View {
        HStack(spacing: DesignTokens.Space.xs) {
            MetadataIcon(name: "hash")
            Text(metadata.key)
                .font(DesignTokens.TypeRole.key)
                .layoutPriority(1)
            Text(verbatim: "·")
            MetadataIcon(name: "project")
            Text(metadata.assignee)
            Text(verbatim: "·")
            Text(metadata.typeName)
            Text(verbatim: "·")
            Text(metadata.projectName)
        }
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
