# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets
(Cursor code kept, hidden).

## Now
- Release 0.2.0 built (`build/LimitLantern-0.2.0.dmg`): Antigravity via `agy usage --json`, Cursor hidden,
  "% left" everywhere, popover columns, Dashboard rows with pace marker. 53 tests pass. Plan and spec archived.

## Next step
(Owner) install the 0.2.0 DMG, check the menu bar text and the alert editor read "% left", and that
Antigravity shows live numbers. Then task/TASKS.md "Public release".

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- Xcode not installed (deferred).
- "Limit Lantern" trademarks and domain unchecked.
- Release bundle ID `dev.limitlantern.app` is a placeholder; change before the first public release if wanted.

## Blocked
Nothing.
