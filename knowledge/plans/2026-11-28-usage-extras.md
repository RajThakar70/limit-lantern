# Usage extras implementation plan

> Execution: inline in one session, test first, one commit per task.

**Goal:** quiet hours and battery saving, a weekly summary, and token counts from local logs.
**Spec:** [../specs/2026-11-28-usage-extras-design.md](../specs/2026-11-28-usage-extras-design.md)
**Stack:** Swift 6, SwiftUI, Swift Testing, Command Line Tools only.

## Global constraints
- New fields in saved `Codable` types are optional (old settings must still load).
- No new dependencies. Colors and spacing come from `Theme`.
- Log reading is off by default; only time, model and token counts are decoded; nothing is stored.
- Provider data stays primary; logs never feed limits or percentages.

## Review focus
1. Settings saved by 0.1.0 load with rules intact (Task 1 test).
2. Quiet hours across midnight, and from == to meaning never (Task 1).
3. Duplicate log records and half-written lines counted once or skipped (Task 3).
4. First install: no weekly notice about data that doesn't exist (Task 2).
5. A reset used before expiry is not reported as expired (Task 2).

### Task 1: quiet hours and battery saving
Files: `Notifications/AlertSettings.swift`, `Notifier.swift`, `Polling.swift`, `Power.swift` (new),
`UsageStore.swift`, `Settings/AlertsTab.swift`; test `ExtrasTests.swift`.
- `struct QuietHours { var isOn; var from: Int; var to: Int }` (minutes after midnight; 1320, 420),
  `func contains(_ date: Date, calendar: Calendar) -> Bool`
- `AlertSettings.quiet: QuietHours?`, `func isQuiet(_ date: Date, calendar: Calendar) -> Bool`
- `Polling.saving: TimeInterval = 900`; `interval(after:now:saving: Bool = false)`
- `Power.isSaving: Bool` (battery or Low Power Mode)
- Quiet: notices are still returned for the list, not delivered.

### Task 2: weekly summary
Files: `Weekly.swift` (new), `UsageStore.swift`, `Notifier.swift`, `Dashboard/AccountPage.swift`,
`Settings/AlertsTab.swift`.
- `struct ResetRecord: Codable { provider, expiry: Date, firstSeen: Date?, lastSeen: Date }`
- `Weekly.track(_ resets: [FreeReset], of: ProviderID, into: [ResetRecord], now:) -> [ResetRecord]`
  (first observation of a provider records `firstSeen = nil`; undated lists change nothing)
- `struct WeekSummary { peakWeekly: Double?, timesNearlyFull: Int, activeDays: Int, resetsGained: Int, resetsExpired: Int, used: Double }`
- `Weekly.summary(samples: [Sample], resets: [ResetRecord], now:) -> WeekSummary`
- `Weekly.dueSince(lastSent: Date?, now:, calendar:) -> Bool` (Monday 09:00; nil last = not due)
- `AlertSettings.weekly: Bool?` (nil = on). Notice kind `.rule`, title "Your week".

### Task 3: tokens from local logs
Files: `Tokens.swift` (new), `UsageStore.swift`, `Dashboard/Charts.swift`, `AccountPage.swift`,
`Settings/DisplayTab.swift`.
- `struct TokenRecord { key: String, day: Date, model: String, input: Int, output: Int, cached: Int }`
- `TokenLog.claude(_ text: String) -> [TokenRecord]` (key = message id + request id)
- `TokenLog.codex(_ text: String, file: String) -> [TokenRecord]` (model from `turn_context`;
  repeated totals skipped; input excludes cached)
- `TokenLog.merged(_:) -> [TokenRecord]` (one per key, the one with most output)
- `actor TokenReader { func read(_ id: ProviderID, since: Date) -> [TokenRecord] }`, cache by file date
- UserDefaults `readLocalTokens` (false).
