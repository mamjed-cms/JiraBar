import SwiftUI

/// The anchor's body and buttons at the top of the list region (§2.2 order 4): `.callout` `.secondary`
/// lines, then one row of buttons, the prominent default trailing (Return), any other `.bordered`.
/// Find statements (no match, still loading) use the same block under the find field.
struct StatementBlock: View {
    let statement: StatementContent
    let perform: (PopoverCommand) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.s) {
            ForEach(statement.lines, id: \.self) { line in
                Text(line)
                    .font(DesignTokens.TypeRole.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !statement.buttons.isEmpty {
                HStack(spacing: DesignTokens.Space.s) {
                    Spacer(minLength: 0)
                    ForEach(statement.buttons.reversed(), id: \.title) { button in
                        StatementButton(button: button, perform: perform)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The prominent default button, or a bordered secondary one.
private struct StatementButton: View {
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
