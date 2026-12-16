# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets
(Cursor code kept, hidden).

## Now
- Antigravity + new limit bars: design agreed in chat 2026-12-16, being written up; plan to follow.
- Shipped: themed popover, Dashboard, Settings, alerts (Mac and ntfy), DMG pipeline, weekly summary,
  quiet hours, local token counts. 46 tests pass. Open-source items in [task/TASKS.md](task/TASKS.md).

## Next step
Write the design for Antigravity (via `agy usage --json`), hiding Cursor and "% left" bars with a pace
marker, then the plan, then build. Afterwards (owner): sign out and back in once, try the DMG.

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- Xcode not installed (deferred).
- "Limit Lantern" trademarks and domain unchecked.
- Release bundle ID `dev.limitlantern.app` is a placeholder; change before the first public release if wanted.

## Blocked
Nothing.
