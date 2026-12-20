---
type: task-doc
summary: "Plan: limit line colours, token and API-value tiles, cost switch on the tokens chart, Dashboard polish"
updated: 2026-12-20
stage: none
---
# Dashboard colours, tokens and cost — implementation plan

## Goal

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Distinct colours per limit line, token and API-value tiles from local logs, a Tokens/Cost switch, and a cleaner Dashboard.

**Architecture:** A new `Pricing` enum prices a `TokenRecord`; a new `TokenTiles` view sums today's and 30 days' records; `ClaudeProvider.parse` reads the plan tier. Existing `TokenReader` data (`UsageStore.tokens`) feeds both. No new dependencies.

**Tech Stack:** Swift 6, SwiftUI, Swift Charts, Swift Testing (`swift test`).

**Spec:** `knowledge/design/2026-12-20-dashboard-tokens-cost-design.md`

## Notes

### Global Constraints
- macOS 15+, no new packages. Colours and sizes only through `Theme`.
- Prices per 1M tokens exactly as in the spec; a model without a price is never given one.
- Plan prices: Claude Pro 20, Max 5x 100, Max 20x 200; Codex Plus 20, Pro 200 (USD per month).
- Tests are logic only; the look is checked by the owner (no UI driving on the owner's Mac).

### Review Focus
- `claude-sonnet-5` must not take `claude-sonnet-5-5`'s price or the reverse (prefix match, longest key first). Test in Task 1.
- Alias models in Claude logs (`opus`, `sonnet`, dated ids like `claude-opus-5-5-20261101`): aliases get no price, dated ids match their base. Test in Task 1.
- No logs (reading turned off, or Antigravity): no tiles and no empty cards. Test in Task 3 (`TokenSummary` of `[]` is nil).
- "Today" is the local calendar day, not the last 24 hours. Test in Task 3.
- Unknown Claude tier: plan label stays "Max", the comparison is left out. Test in Task 2.

## Steps

### Task 1: Prices

**Files:** Create `Sources/LimitLantern/Pricing.swift`; Test `Tests/LimitLanternTests/PricingTests.swift`

**Interfaces — Produces:**
`enum Pricing { static func cost(_ record: TokenRecord) -> Double?` (USD, nil if the model has no price)
`static func monthly(_ id: ProviderID, plan: String?) -> Double? }`

- [x] Write `pricesKnownModelsAndNotAliases`: a record of 1M input, 1M cached, 1M output on `claude-opus-5-5` costs `4 + 0.20 + 20`; `claude-sonnet-5` costs `2 + 0.20 + 10`; `claude-sonnet-5-5` costs `2 + 0.10 + 10`; `claude-opus-5-5-20261101` equals `claude-opus-5-5`; `opus` and `gpt-9` return nil; `gpt-6.2-sol` costs `2 + 0.10 + 10`. `monthly(.claude, "Max 5x") == 100`, `monthly(.codex, "Pro") == 200`, `monthly(.claude, "Max") == nil`.
- [x] Run `swift test --filter pricesKnown`: fails (no `Pricing`).
- [x] Implement with the spec's table; match the longest key that prefixes the model. Claude `input` already includes cache writes, priced at the input rate: `shortcut:` comment (understates writes by 25%; split if exact cost matters).
- [x] Run the test: passes. Commit `[ADD] API prices per model for token cost estimates`.

### Task 2: Claude plan tier

**Files:** Modify `Sources/LimitLantern/Providers/Claude.swift`, `knowledge/fixtures/claude-usage-max.json`, `Tests/LimitLanternTests/ProviderTests.swift`, `knowledge/notes/providers.md`

**Interfaces — Produces:** `snapshot.plan` is `"Max 5x"` / `"Max 20x"` / `"Pro"` when the tier is known, otherwise the capability name as today.

- [x] Add `"event_props": {"tier": "claude_max_5x"}` to the Max fixture's `cedar_ember`; extend `claudeMaxNamesFableLimitAndReset` with `#expect(snapshot.plan == "Max 5x")`; `claudeUsage` keeps `plan == "Pro"` (no tier).
- [x] Run: fails.
- [x] Decode `cedarEmber.eventProps.tier` (seen live 2026-12-20 as `claude_max_5x`; the label change is needed for the plan comparison); `claude_max_5x` → "Max 5x", `claude_max_20x` → "Max 20x", `claude_pro` → "Pro"; anything else keeps the `plan` argument.
- [x] Run all tests: pass. Note the field in providers.md. Commit `[UPDATE] show Claude's Max tier from the usage response`.

### Task 3: Token tiles

**Files:** Create `Sources/LimitLantern/Dashboard/TokenTiles.swift`; Modify `Sources/LimitLantern/Dashboard/AccountPage.swift`; Test `Tests/LimitLanternTests/DisplayTests.swift`

**Interfaces — Consumes:** `Pricing.cost`, `Pricing.monthly`. **Produces:**
`struct TokenSummary: Equatable { tokensToday: Int; costToday: Double; cost30: Double; cacheShare: Double; unpriced: Bool }`
`static func TokenSummary.make(_ records: [TokenRecord], now: Date, calendar: Calendar) -> TokenSummary?` (nil for no records)
`struct TokenTiles: View { summary: TokenSummary; monthly: Double? }`

- [x] Write `tokenSummaryCountsTodayAndCache`: two Opus records (one at 00:30 local today, one at 23:30 yesterday) → `tokensToday` counts input+output of today's only; `cost30` sums both; `cacheShare == cached / (input + cached)`; a third record on `opus` sets `unpriced`. `make([], …) == nil`.
- [x] Run: fails.
- [x] Implement `make` (comment: Claude input includes cache writes, so `cacheShare` reads slightly low); `TokenTiles` shows four tiles in a 2×2 grid: "Tokens today", "API value today", "API value, 30 days" with "on a $N plan" under it when `monthly` is known, "From cache". Footnote when `unpriced`: "Some models have no listed price and count as tokens only."
- [x] In `AccountPage`, show `TokenTiles` above `charts(snapshot)` when `TokenSummary.make(tokens, …)` is non-nil, with `Pricing.monthly(id, plan: snapshot.plan)`.
- [x] Run all tests: pass. Commit `[ADD] token and API value tiles on the Claude and Codex tabs`.

### Task 4: Chart colours, cost switch, polish

**Files:** Modify `Sources/LimitLantern/Dashboard/Charts.swift`, `Sources/LimitLantern/Dashboard/AccountPage.swift`, `Sources/LimitLantern/Theme.swift` if a size is added

- [x] Test `seriesColoursAreDistinct`: the first 6 `Theme.Colors.series` colours differ, for both schemes. Fails until each `Palette.series` has 6 entries and `series(_:)` drops the appended `dim`.
- [x] `LimitsChart`: colours `names.indices.map(Theme.Colors.series)`; keep the `visible` filter (domain crash guard); `AreaMark(..., series: "\(name)area", stacking: .unstacked)` at low opacity under recorded points only.
- [x] `TokenUsageChart`: segmented "Tokens / Cost" picker; Cost bars use `Pricing.cost` (unpriced count 0); in Cost mode the Y axis, caption ("Last 30 days: $X API value"), footnote ("Estimated at API prices, cache reads included") and tooltip use currency.
- [x] Polish: section spacing `Theme.Spacing.xl` between cards; tile numbers in `Theme.Fonts.percent`; card titles keep `Theme.Fonts.title`.
- [x] `swift test` passes; `scripts/run.sh` launches without a crash report in `~/Library/Logs/DiagnosticReports`. Add `[verify]` task for the owner to check the look. Update `knowledge/notes/architecture.md` if it lists Dashboard parts. Commit `[UPDATE] distinct limit colours, cost view and Dashboard spacing`.
