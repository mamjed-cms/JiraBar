# AGENTS.md

Practical guidance for AI agents working on JiraBar.

## Project Snapshot

- Native macOS menu bar app (Swift 5 language mode, minimum macOS 26, `SWIFT_STRICT_CONCURRENCY=complete`)
- Two Xcode targets: `jiraBar` (app) and `jiraBarTests` (hostless unit tests)
- Polls Jira REST API on a timer and renders issues in an `NSMenu`
- `AppDelegate` is the central coordinator for menu lifecycle and refresh logic
- SwiftUI is used for Preferences and About windows only

## High-Signal Files

- `JiraBar/AppDelegate.swift`: status bar lifecycle, timer, menu rebuild, window hosting
- `JiraBar/Jira/JiraClient.swift`: Jira API calls, auth headers, credential validation
- `JiraBar/Views/PreferencesView.swift`: Cloud/Server settings UI and Test button behavior
- `JiraBar/Extensions/DefaultsExtensions.swift`: Defaults keys, enums, Keychain keys
- `JiraBar/Keychain.swift`: `@FromKeychain` / `@KeychainStorage` wrappers
- `JiraBar/Core/`: pure Foundation-only code, compiled into BOTH the app and the test bundle. No Alamofire/Defaults/Keychain/AppKit imports here.
  - `JiraEndpoints.swift`: every Jira URL (validates org name, percent-encodes issue keys and JQL; returns nil for invalid input)
  - `JiraAuth.swift`: request headers per instance/auth type
  - `VersionComparator.swift`: update check comparison against the GitHub `tag_name`
  - `NotificationGate.swift`: throttles background-refresh error notifications (one per refresh generation; identical message not repeated until a successful refresh)
  - `IssueCountTitle.swift`: status bar title, with a trailing `+` when more issues match than were returned
  - `CachedSecret.swift`, `RefreshInterval.swift`, `JiraTypes.swift`, `JiraDtos.swift`, `GithubDtos.swift`

## Auth and Instance Model

- `instanceType`: `.cloud` or `.server`
- `serverAuthType`: `.pat` or `.basic`
- Cloud:
  - Base URL: `https://{org}.atlassian.net`
  - API: v3 for search (`/rest/api/3/search/jql`)
  - Auth: Basic (`jiraUsername` + `jiraToken`)
- Server/Data Center:
  - Base URL: `jiraHost` (trim trailing slash)
  - API: v2 (`/rest/api/2/...`)
  - PAT: Bearer (`jiraServerToken`)
  - Basic: username/password (`jiraServerUsername` + `jiraServerToken`)

## Storage Rules

- Secrets stay in Keychain only (`jiraToken`, `jiraServerToken`)
- UserDefaults keys are defined in `DefaultsExtensions.swift`; do not invent ad-hoc keys
- Preserve existing key names unless a migration is explicitly requested

## Networking Conventions

- Use Alamofire with closure-based callbacks (current project style)
- Keep auth/header construction centralized in `JiraClient`
- Handle Cloud vs Server differences explicitly (URL, API version, auth type)
- Transitions arrive with the search itself (`expand=transitions` on `/rest/api/3/search/jql` and `/rest/api/2/search`); there is no per-issue transitions GET. `transitionsURL` is used only for the transition POST.
- `getIssuesByJql` returns a `Result`: on failure `AppDelegate` keeps the previous menu and count, and error notifications for background refreshes go through `NotificationGate`. User-initiated actions and the launch update check notify directly.
- Each refresh bumps `refreshGeneration`; completions from older generations are dropped, and the menu is built off-screen and swapped in one step.
- Response handlers must stay on the main queue (`queue: .main`), because they use `MainActor.assumeIsolated`, which traps on any other queue

## Build and Verify

- Build command (no signing certificate needed locally or in CI):
  - `xcodebuild -project jiraBar.xcodeproj -scheme jiraBar -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build`
- Test command (same, with `test`). Tests use Swift Testing (`import Testing`) in `jiraBarTests/`.
  - The test target is hostless (no `TEST_HOST`): the app never launches. It compiles `JiraBar/Core/` directly, so anything that needs testing without AppKit/Alamofire/Defaults belongs in `Core/`.
- Minimum macOS is 26.0, set once at project level (do not add target-level overrides).
- CI (`.github/workflows/build.yml`, runner `macos-26`) uses the runner's default Xcode (macOS 26 SDK, Swift 6.2) and prints `xcodebuild -version` and `swift --version`. Alamofire 5.12.x ships a Swift 6.2 manifest, so no newer toolchain is needed.
- UI is not covered by tests. Manually verify:
  1. Menu bar icon appears and refreshes on interval
  2. Preferences save and reload correctly for Cloud and Server modes
  3. Issue grouping and transitions still work
  4. About and external links still open

## Current Tech Debt

- `sendNotification` lives in `JiraClient.swift` (the old duplicate in `Notifications.swift` is gone)
- Deferred, because they would not be behaviour-identical (see the modernization notes):
  - `NSApp.activate(ignoringOtherApps: true)` in `AppDelegate`: `NSApp.activate()` is cooperative and may not bring the window forward
  - `NSImage.tint` still uses `lockFocus`: the drawing-handler replacement renders at display resolution, so output would differ
- Network callbacks use closures. `JiraClient`/`GithubClient` are `@MainActor` and their completions are `@MainActor @Sendable`.
- Defaults is imported with `@preconcurrency` because `Defaults.Key` is not `Sendable` upstream.
- The app runs as an agent (`INFOPLIST_KEY_LSUIElement = YES`) and also calls `setActivationPolicy(.accessory)`; both are intentional.
- `Main.storyboard` has an unreachable "Window Controller" warning (storyboard changes were out of scope).

## Entitlements

- Keep sandbox/network client entitlements as-is
- Do not add `com.apple.security.network.server`
