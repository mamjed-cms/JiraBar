import AppKit
import SwiftUI

/// E1's four fixed lines under the selected row (§2.2 order 5, OD-V1), indented to the summary's leading
/// edge, with no background, card or border: (1) the status and "Move to…", with "Open in Jira" at the
/// trailing end, both small controls on one line; (2) the reason in words; (3) the change time, with the
/// "New" or "Changed" marker (or a fresh "Moved to …") after it; (4) the metadata, on a line of its own so
/// it no longer truncates. A held move failure replaces lines 2 and 3, so the expansion never grows.
/// It belongs to the selected row's block but sits below the highlight, which covers only the row line.
struct ExpandedIssueLines<Model: PopoverModel>: View {
    let model: Model
    let expansion: Expansion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch expansion {
            case .issue(let issue): IssueLines(model: model, issue: issue)
            case .unlistedKey(let key, let line): KeyLines(model: model, key: key, line: line)
            }
        }
        .font(DesignTokens.TypeRole.callout)
        .padding(.leading, DesignTokens.Layout.contentInset + DesignTokens.Layout.expansionIndent)
        .padding(.trailing, DesignTokens.Layout.contentInset)
        .padding(.top, DesignTokens.Space.xs)
        .padding(.bottom, DesignTokens.Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct IssueLines<Model: PopoverModel>: View {
    let model: Model
    let issue: ExpandedIssue

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
            HStack(alignment: .center, spacing: DesignTokens.Space.s) {
                Text(issue.statusText)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: issue.isMovePending ? nil : DesignTokens.Layout.statusNameMax, alignment: .leading)
                    .fixedSize(horizontal: true, vertical: false)
                if issue.showsMove {
                    MoveButton(model: model, isEnabled: issue.moveEnabled)
                }
                Spacer(minLength: 0)
                OpenInJiraButton(action: openInJira)
            }
            if let message = issue.inlineMessage {
                failureText(message)
                    .lineLimit(2, reservesSpace: true)
                    .truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel([message.text, message.detailText].compactMap(\.self).joined(separator: " "))
            } else {
                Text(issue.reasonLine)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
                ChangeLine(text: issue.changedLine, word: issue.trailingWord)
            }
            MetadataLine(metadata: issue.metadata)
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

/// Line 3: "Changed in Jira 3 hr. ago", then the marker word (or a fresh "Moved to …") in `.primary`, so a
/// change since the last look reads as part of the change time instead of floating on its own.
private struct ChangeLine: View {
    let text: String
    let word: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.xs) {
            Text(text)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
            if let word {
                Text(verbatim: "·")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(word)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .layoutPriority(1)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The "Open {KEY} in Jira" row, expanded: why it is not listed, and "Open in Jira" at the same place.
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
            OpenInJiraButton(action: openInJira)
        }
    }

    private func openInJira() {
        model.perform(.route(.issue(key: key)))
    }
}

/// A1, the default action (Return): small and prominent, the same size as "Move to…".
private struct OpenInJiraButton: View {
    let action: () -> Void

    var body: some View {
        Button(PopoverCopy.openInJira, action: action)
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .fixedSize()
    }
}

/// The `hash` icon and key in the monospaced key style, then the `project` icon with the assignee, the
/// type and the project (owner-restored icons, template-rendered at their menu size). One run of text on
/// a line of its own, so a long value truncates at the tail and the key, which comes first, stays whole.
private struct MetadataLine: View {
    let metadata: IssueMetadata

    var body: some View {
        let hash = Text(MetadataIcon.hash).baselineOffset(MetadataIcon.baselineOffset)
        let project = Text(MetadataIcon.project).baselineOffset(MetadataIcon.baselineOffset)
        let key = Text(metadata.key).font(DesignTokens.TypeRole.key)
        Text("\(hash) \(key) · \(project) \(metadata.assignee) · \(metadata.typeName) · \(metadata.projectName)")
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.tail)
            .accessibilityLabel([metadata.key, metadata.assignee, metadata.typeName, metadata.projectName].joined(separator: ", "))
    }
}

/// The owner-restored `hash` and `project` icons, drawn at 12 pt as template images so they take the
/// text's colour inside a run of text.
@MainActor
private enum MetadataIcon {
    static let hash = image(named: "hash")
    static let project = image(named: "project")
    /// Sits the 12 pt icon on the callout capitals rather than above them.
    static let baselineOffset = -1.5

    private static func image(named name: String) -> Image {
        guard let source = NSImage(named: name)?.copy() as? NSImage else { return Image(name) }
        source.size = NSSize(width: DesignTokens.Layout.metadataIcon, height: DesignTokens.Layout.metadataIcon)
        source.isTemplate = true
        return Image(nsImage: source)
    }
}
