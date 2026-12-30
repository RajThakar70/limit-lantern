# Architecture

Swift package (no .xcodeproj), macOS 15+, SwiftUI.

- Dev app: `./scripts/run.sh` (LimitLantern-dev, ID `dev.llmusagetracker.app`)
- Release: `./scripts/dmg.sh` (Limit Lantern, ID `io.github.rajthakar70.limitlantern`), see [release.md](release.md)
- Tests: `./scripts/test.sh`, with sample provider replies in `Tests/Fixtures/`
- README pictures: `./scripts/screenshots.sh`

`scripts/bundle.sh` assembles the .app for both builds.

## Data flow

```mermaid
flowchart LR
  Web["Claude and Codex web APIs"]:::input
  CLI["Antigravity CLI (agy usage --json)"]:::input
  Logs["Local CLI logs (opt-in)"]:::input
  Sess["Session (ephemeral GETs)"]:::gate
  Store["UsageStore (5m / 1m / 15m polling)"]:::ai
  Hist["History, Forecast and Weekly"]:::ai
  Rules["Alert rules and quiet hours"]:::gate
  UI["Menu bar, Popover and Dashboard"]:::output
  Alerts["Mac notifications and ntfy push"]:::output

  Web --> Sess --> Store
  CLI --> Store
  Logs --> Store
  Store --> Hist --> UI
  Store --> Rules --> Alerts
  Store --> UI
```

## Source map

`Sources/LimitLantern/`

| File | Does |
|---|---|
| `App.swift` | Scenes, Dock click, menu bar label |
| `Updater.swift` | Sparkle checks |
| `Models.swift` | `ProviderID`, `UsageSnapshot`, `UsageWindow`, `FreeReset` |
| `Providers/` | Fetch and parse, one file per provider |
| `Providers/Antigravity.swift` | Locate agy, run its usage command and parse quota windows |
| `Session.swift` | Cookie-scoped GETs (no redirects), sign out |
| `UsageStore.swift` | State and background refresh loop |
| `Polling.swift`, `Forecast.swift`, `History.swift` | Timing, burn rate, JSON history |
| `Notifications/` | `AlertSettings` (user rules), `Rules` (pure), `Notifier`, `PhonePush` (ntfy), `Samples` |
| `PopoverView.swift`, `Dashboard/`, `Settings/`, `Components.swift` | UI |
| `FitWindow.swift` | Keeps the popover window as tall as its content |
| `NotificationBell.swift`, `Dashboard/ChartHover.swift`, `Dashboard/SplitRow.swift` | Unread bell; chart popups; 70/30 row |
| `Activity.swift`, `JSONFile.swift` | Trend, session peaks, product records; JSON storage |
| `MenuBarIcon.swift`, `ProviderIcon.swift` | Menu bar image and which account; provider app icons |
| `Weekly.swift`, `Tokens.swift`, `Power.swift` | Weekly summary and reset records; local log reader; battery |
| `Pricing.swift`, `Dashboard/TokenTiles.swift` | API prices per model and plan; token and API-value tiles |
| `Theme.swift` | Both color schemes, icons, spacing, fonts. Windows use `.themed()` (also colors the title bar; `ResetSizeOnClose` keeps default sizes) |

Views the popover and Dashboard draw take plain values (`...Content`), so they can be rendered with
sample data. `UsageStore` can't be created in tests (notifications need the app bundle).

## Storage and logging

`~/Library/Application Support/<app name>/` holds `history.json`, `shares.json`, `notifications.json` and
`resets.json`. Alert rules and flags are in UserDefaults. Sign-ins are in the WebKit data store: load it with
`dataRecords` before reading cookies. Emails are shown, never saved.

Failed requests are logged under the running bundle ID (host and status only). For the dev app:
`log show --predicate 'subsystem == "dev.llmusagetracker.app"' --last 1h`

Without Xcode: no SwiftData macros, no `#Preview`; tests need the flags in `scripts/test.sh`.
