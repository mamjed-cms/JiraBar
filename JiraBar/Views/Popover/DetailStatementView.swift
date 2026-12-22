import SwiftUI

/// A statement in place of an issue (all-clear variants, empty, unconfigured, unavailable, identity,
/// find): its bold first line is the heading; text sits at the top of E1 and its buttons in the
/// button row, the prominent one trailing.
struct DetailStatementView: View {
    let statement: DetailStatement
    let perform: (PopoverCommand) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
            Text(statement.title)
                .font(DesignTokens.TypeRole.detailSummary)
                .lineLimit(2)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h1)
            ForEach(statement.lines, id: \.self) { line in
                Text(line)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if !statement.buttons.isEmpty {
                HStack(spacing: DesignTokens.Space.s) {
                    Spacer(minLength: 0)
                    ForEach(statement.buttons.reversed(), id: \.title) { button in
                        StatementButtonView(button: button, perform: perform)
                    }
                }
            }
        }
    }
}

/// The prominent default button, or a bordered secondary one.
struct StatementButtonView: View {
    let button: CommandButton
    let perform: (PopoverCommand) -> Void

    var body: some View {
        if button.isProminent {
            Button(button.title, action: run)
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
        } else {
            Button(button.title, action: run)
                .buttonStyle(.bordered)
                .controlSize(.regular)
        }
    }

    private func run() {
        perform(button.command)
    }
}
