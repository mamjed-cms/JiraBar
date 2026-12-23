import SwiftUI

/// Jira's status category drawn as a fill state (§2.3 signature move); small progress while a move runs.
/// A stage change after a move replaces the symbol in place.
struct StageSymbol: View {
    let stage: WorkflowStage?
    var isPending = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if isPending {
                ProgressView()
                    .controlSize(.mini)
                    .accessibilityHidden(true)
            } else if let stage {
                Image(systemName: PopoverSymbols.stage(stage))
                    .font(.system(size: DesignTokens.Layout.stageSymbol))
                    .foregroundStyle(.secondary)
                    .contentTransition(MotionTokens.symbolTransition(reduceMotion: reduceMotion))
                    .accessibilityHidden(true)
            }
        }
        .frame(width: DesignTokens.Layout.stageSymbol, height: DesignTokens.Layout.stageSymbol)
    }
}
