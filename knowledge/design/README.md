# Design mock-ups, round 3

Open `mockups.html`. Option A (stacked cards), dark only. Two themes, chosen in a new Settings >
Theme tab: Warm dark (default) and Neon Dracula. Status: **approved and built**
(2026-11-26); the Swift code is now the reference. Numbers are made up.

## New in this round
- Trend mark beside each percentage. It follows the "left" shown (2026-12-16): ▼ left is falling
  (usage rising), ▲ rising, – unchanged. Neutral color; only ▼ turns warning color when the limit
  would fill before resetting.
- Claude usage by product over time; donut on the first day.
- Notifications tab in the Dashboard, with filters and an empty state.

## Mapping to Theme.swift
- Scheme colors are the CSS variables at the top of `mockups.html`; names match `Theme.Colors`.
  New: `p1`-`p3` (product and model series), `button`/`onbutton` (primary buttons and switches:
  muted, because the owner found the accent too bright). Chart series 2 = accent.
- Theme choice: one stored setting that `Theme.Colors` reads; all open views must redraw on change.
- Spacing, radius, popover width, fonts: unchanged.
- Dark only: one color per token, `.preferredColorScheme(.dark)` on each scene. Settings forms need
  `.scrollContentBackground(.hidden)` and `.listRowBackground`. Menu bar stays monochrome.
- Neon glow: `.shadow(color:radius:)` on bars, lines and big numbers.
- Color checks: warm and neon shades are lighter than the dataviz guide's band; kept for the look.

## Limit row (2026-12-16, Dashboard only)
- The popover keeps the original `LimitColumn` (owner preferred it), now showing "N% left" with the
  bar filled by what's left; two columns per line in a `Grid`, so Antigravity's four limits make two
  lines (one per model group).
- `LimitRow` in `Components.swift` is used by the Dashboard (28 pt bar, forecast line under it). Left: name, big "N% left" (`Fonts.percent`) and the trend
  mark, at a fixed minimum width so bars line up. Right: the bar.
- Bar fill = what's left, in the provider color. The used part is hatched (1 pt diagonals, `dim` at
  0.35, drawn with a `Canvas`) on `raised` at 0.5.
- Pace marker: 2 pt white capsule at `(resetsAt − now) / windowLength` ("5-hour" 5 h, "Weekly"
  7 days, else no marker). Fill left of the marker = using faster than evenly.
- Pill at the bar's right end: `arrow.clockwise` + "3h 11m", and `· ticket N` when free resets are
  banked. Dark `surface` at 0.85.
- "% left" everywhere it's shown: menu bar text and bars, the limits chart (axis and hover), alert
  titles ("Claude Weekly: 10% left") and the alert editor. Stored data stays "used"; the editor
  converts with `AlertRule.leftPercent(fromStored:)` / `stored(fromLeft:)`.

## Building it (macOS 15)
- Limits chart: `LineMark`; dashed series for the forecast; dotted `RuleMark` per `crosses` rule;
  hover with `chartXSelection`. Product split: `LineMark`, donut with `SectorMark`.
- Equal card heights: `Grid`, or the `fixedSize` trick in `DashboardView`.

## New data the app does not have yet
- Product split: only this week's `breakdown` arrives. Store one per day from now on.
- Notification log: store each `Notice` with time, account and kind; keep 30 days.
- Trend: compare with the previous different value in history.
- 5-hour sessions: peak per session from history.
- Activity grid: Codex `daily`; Claude and Cursor from history (only while Limit Lantern ran).
