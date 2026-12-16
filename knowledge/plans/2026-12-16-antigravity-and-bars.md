# Antigravity, hidden Cursor, "% left" bars: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: use superpowers:executing-plans for your own track.
> Steps use checkbox (`- [ ]`) syntax.

**Goal:** add Antigravity (through `agy usage --json`), hide Cursor, and replace the limit columns with
full-width "% left" rows that have a pace marker.

**Architecture:** two independent tracks in separate worktrees. Track A covers the provider and
visibility. Track B covers the display (rows and wording). Stored data stays "used". Every "left"
value is worked out at display time.

**Tech Stack:** Swift 6 package, SwiftUI, Swift Testing, Command Line Tools only (`./scripts/test.sh`).

**Spec:** [../specs/2026-12-16-antigravity-and-bars-design.md](../specs/2026-12-16-antigravity-and-bars-design.md)

## Global Constraints
- Read-only: never call any endpoint or command that changes an account. Never read agy's or
  Google's credential files.
- `usedFraction` stays the stored value. History, forecasts and alert thresholds keep storing "used".
- Shown text says "left": `left = 1 − used`, and the alert editor shows `100 − stored`.
- Cursor's code stays. It is hidden only through `ProviderID.visible`.
- Commit after each task. Use the `[TAG] description` subject (TAG is one of ADD, UPDATE, FIX,
  REFACTOR, DOCS, TEST), with the trailer `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
  Stage files by name. Never push. Don't edit knowledge/PROGRESS.md or knowledge/task/TASKS.md.
- `./scripts/test.sh` must pass at the end of every task (46 tests before this work).

## Review Focus
1. agy missing or signed out: the app shows a clear message, with no crash and no endless "Checking".
   (A1 test: `parse` of a failed status throws `.signedOut`.)
2. A bucket with no `reset_time` or no `remaining_fraction`: the row still shows, with no pill or
   "–" and no pace marker. (A1 test and B1 test.)
3. agy hangs: the 90 s timeout ends the run and counts as an error, not as signed out. (A2: the
   timeout is in the code; covered by review.)
4. A saved menu bar choice or alert rule pointing at Cursor: it must not show a hidden provider.
   (A3 test: `MenuBarIcon.account("cursor", …)` falls back to auto.)
5. Alert editor round-trip: typing 10% left stores 90, and the editor shows 10% again. (B2 test.)

---

## Track A: Antigravity and hidden Cursor
Files A owns: `Models.swift`, `Providers/Antigravity.swift` (new), `Providers/Shared.swift`, `Theme.swift`,
`Settings/AccountsTab.swift`, `Settings/DisplayTab.swift`, `Settings/DevTestingTab.swift`,
`Dashboard/DashboardView.swift`, `PopoverView.swift` (only the `ForEach` at line 61), `App.swift`,
`MenuBarIcon.swift` (only `account`), `Settings/AlertsTab.swift` (only the provider picker at line 98),
`knowledge/notes/providers.md`, `knowledge/architecture.md`, `knowledge/decisions.md`,
`knowledge/product.md`, `Tests/LimitLanternTests/ProviderTests.swift`.

### Task A1: parse agy output
**Interfaces produced:** `ProviderID.antigravity` (rawValue `"antigravity"`, name "Antigravity",
host `"antigravity.google"`, `ownDomains` `[]`, loginURL `https://antigravity.google`), plus
`struct AntigravityProvider: UsageProvider` with `static func parse(_ data: Data, now: Date) throws -> UsageSnapshot`.

- [ ] Write the failing test `antigravityGroupsAndWindows` in ProviderTests, using
  `knowledge/fixtures/agy-usage.json` (already present):
  - `windows.map(\.name) == ["Gemini · 5-hour", "Gemini · Weekly", "Claude & GPT · 5-hour", "Claude & GPT · Weekly"]`
  - used values rounded to 2 places: `[0.10, 0.07, 0.0, 0.5]`
  - `windows[2].resetsAt == nil`, and `windows[1].resetsAt == parseDate("2026-12-22T11:45:01Z")`
  - `plan == nil`, `freeResets.isEmpty`
- [ ] Write the failing test `antigravityFailureIsSignedOut`: a JSON body with `"status":"ERROR"` makes
  `parse` throw `ProviderError.signedOut`. Unknown group names keep their own name, and a missing
  `remaining_fraction` gives `usedFraction == nil`.
- [ ] Run `./scripts/test.sh` and see both fail to compile.
- [ ] Implement. In each group, put 5h before weekly. The window suffix is `5h` → "5-hour" and
  `weekly` → "Weekly". Shorten the group names "Gemini Models" → "Gemini" and
  "Claude and GPT models" → "Claude & GPT". Add `.antigravity` to every `switch` (Shared, Theme).
  Colours: warm `hex(0x7B8CDE)`, neon `hex(0x6B7BFF)`. Icon bundle `com.google.antigravity`,
  symbol `"arrow.up.forward"`.
- [ ] Tests pass. Commit `[ADD] parse Antigravity quota from agy usage output`.

### Task A2: run agy
**Interfaces produced:** `AntigravityProvider.fetch(cookies:)` ignores cookies and runs agy.
`ProviderError.cliMissing`, with the text "Install the Antigravity CLI (agy) and sign in."

- [ ] Failing test `agyIsFoundOnTheFixedPaths`:
  `AntigravityProvider.findAgy(in: [tmpDirWithExecutableAgy]) != nil`, and an empty list gives `nil`.
- [ ] Implement `static func findAgy(in dirs: [URL] = defaultDirs) -> URL?`. The defaults are
  `~/.local/bin`, `/opt/homebrew/bin` and `/usr/local/bin`, checked with `isExecutableFile`.
  `fetch` runs `agy usage --json` through `Process`:
  - stdin from `/dev/null`, working directory `FileManager.default.temporaryDirectory`;
  - environment set to the current environment plus `AGY_CLI_DISABLE_AUTO_UPDATE=true`;
  - stop the process and throw `ProviderError.http(0)` after 90 s, and cap the output read at 1 MiB;
  - read stdout without blocking the main actor, then call `parse(_, now: .now)`.
- [ ] In `AccountsTab`, the Antigravity row shows the status text "Uses your agy sign-in" (or the
  error) and has no buttons.
- [ ] Tests pass. Commit `[ADD] fetch Antigravity quota by running agy`.

### Task A3: hide Cursor
**Interfaces produced:** `static let visible: [ProviderID] = [.claude, .codex, .antigravity]`.
Swap every UI or refresh use of `ProviderID.allCases` for `ProviderID.visible`: `PopoverView:61`,
`UsageStore:40,70`, `MenuBarIcon:14`, `App:71`, `DisplayTab:13`, `AccountsTab:34`, `DevTestingTab:12`,
`DashboardView:91` and `AlertsTab:98`.

- [ ] Failing test `hiddenProviderIsNotShownInTheMenuBar`:
  `MenuBarIcon.account("cursor", usage: [.cursor: 0.5, .claude: 0.2], changed: [:], expired: [])`
  returns `.claude`. A chosen provider that isn't in `visible` falls back to auto, and auto ignores
  hidden ones.
- [ ] Make the swaps. Tests pass.
- [ ] Docs, in one home each:
  - `notes/providers.md`: an Antigravity section with the command, fields, error cases and the terms
    caveat with its source links.
  - `decisions.md`: replace "Providers for v1: Claude, Codex, Cursor" with
    "Claude, Codex, Antigravity (via `agy usage --json`); Cursor hidden, code kept".
  - `architecture.md`: list the new file.
  - `product.md`: add Antigravity to the "unofficial" risk.
- [ ] Commit `[UPDATE] hide Cursor and list Antigravity in every view`.

## Track B: "% left" rows
Files B owns: `Components.swift`, `PopoverView.swift` (card body only, not line 61),
`Dashboard/AccountPage.swift`, `Dashboard/Charts.swift`, `MenuBarIcon.swift` (only `image` and its
callers' text), `Notifications/Rules.swift`, `Notifications/AlertSettings.swift`,
`Settings/AlertsTab.swift` (lines 100-110 only), `Tests/LimitLanternTests/RulesTests.swift`,
`Tests/LimitLanternTests/DisplayTests.swift` (new), `knowledge/design/README.md`,
`knowledge/decisions.md` (only the trend-mark line).

### Task B1: pace and the row
**Interfaces produced:**
- `func windowLength(_ name: String) -> TimeInterval?`: a name containing "5-hour" gives 18 000,
  "Weekly" gives 604 800, anything else gives nil.
- `func paceFraction(_ window: UsageWindow, now: Date) -> Double?`: `(resetsAt − now) / length`,
  clamped to 0...1. It is nil when the reset time or the window length is unknown.
- `struct LimitRow: View`, with `provider`, `window`, `trend`, `willFill`, `freeResets: Int`, `now`
  and `compact: Bool`. It replaces `LimitColumn` and `UsageBar`; delete those.

- [ ] Failing tests in DisplayTests:
  - `windowLength("Gemini · 5-hour") == 18_000`, `windowLength("Weekly") == 604_800`,
    `windowLength("Monthly") == nil`;
  - with the reset 1 h ahead on "5-hour", `paceFraction ≈ 0.2`; with no reset it is nil; with a reset
    in the past it is 0.
- [ ] Implement the helpers in Components.swift. Then build `LimitRow`:
  - left side: the name (caption, dim), then a big "N% left" (`Theme.Fonts.percent`) and the trend mark;
  - right side: a bar. Its height is about 28 pt, or 16 pt when compact. The fill is the left
    fraction in `Theme.Colors.provider`. The used part is hatched with diagonal 1 pt lines in
    `Theme.Colors.dim` at 0.35 opacity, drawn with a `Canvas`;
  - the pace marker is a 2 pt white capsule;
  - the pill is trailing inside the bar: `↻` (SF `arrow.clockwise`) plus the short countdown
    (`Duration` abbreviated, 2 units). When `freeResets > 0` it adds `· ` + SF `ticket` + the count;
  - use `.accessibilityElement(children: .combine)`.
- [ ] Popover card: stack one `LimitRow(compact: true)` per window, replacing the `HStack` of columns.
  Dashboard `limits`: a `VStack` of rows, each in a `.card()` with the forecast line kept under it.
- [ ] `TrendMark`: the glyph follows "left". `.up` usage shows ▼ with the label "Falling".
  `.down` shows ▲ with "Rising". The warning colour still applies to `.up && willFill`. Update the
  trend line in decisions.md.
- [ ] Tests pass. Check the look with `./scripts/screenshots.sh` in both themes and look at the PNGs.
  Commit `[UPDATE] full-width limit rows with pace marker and reset pill`.

### Task B2: "left" wording in alerts, menu bar and charts
- [ ] Failing RulesTests: update the expected titles to the new copy. They read
  `"Claude Weekly: 20% left"` (was "passed 80%") and `"Claude Weekly: 10% left"`, and the body
  reads `"You have N% left."`. Add `alertEditorRoundTrip`: `AlertRule.leftPercent(fromStored: 90) == 10`
  and `AlertRule.stored(fromLeft: 10) == 90`.
- [ ] Implement:
  - `Rules`: threshold titles become `"\(label): \(100 − top)% left"`.
  - `AlertRule.summary`: "When \(what) drops below \(100 − percent)% left". The condition becomes
    ", if \(100 − onlyIfUsed)% or less left".
  - `AlertsTab`: the "Percent left" and "Only if left at most (%)" fields bind through the two
    conversion helpers.
  - `MenuBarIcon`: the text shows the left percentage and the bars fill by left.
  - `Charts`: limit-over-time lines plot `1 − used`, and the axis and hover text say "left".
- [ ] Tests pass, and so does the screenshot check. Commit `[UPDATE] show "% left" in alerts, menu bar and charts`.
