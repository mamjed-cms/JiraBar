import SwiftUI

/// C4 "New version available": always the last row, only when a newer release exists (P8).
struct UpdateNoticeRow: View {
    let url: URL
    let perform: (PopoverCommand) -> Void

    var body: some View {
        HStack {
            Button(PopoverCopy.updateAvailable, action: openRelease)
                .buttonStyle(.link)
                .font(.footnote)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, DesignTokens.Space.m)
        .padding(.bottom, DesignTokens.Space.s)
    }

    private func openRelease() {
        perform(.route(.releasePage(url)))
    }
}
