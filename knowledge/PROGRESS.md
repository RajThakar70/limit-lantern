# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets
(Cursor code kept, hidden).

## Now
- Antigravity + "% left" bars: built on branch `feat/antigravity-left-bars` ([plan](plans/2026-12-16-antigravity-and-bars.md)); 53 tests pass, live agy fetch works, screenshots updated. Awaiting owner OK to merge.
- Shipped: themed popover, Dashboard, Settings, alerts (Mac and ntfy), DMG pipeline, weekly summary,
  quiet hours, local token counts. 46 tests pass. Open-source items in [task/TASKS.md](task/TASKS.md).

## Next step
Owner OK → merge `feat/antigravity-left-bars` into master, archive the plan and spec, then run the dev app
(`./scripts/run.sh`) and check the menu bar text and alert editor by eye (not covered by screenshots). Afterwards (owner): sign out and back in once, try the DMG.

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- Xcode not installed (deferred).
- "Limit Lantern" trademarks and domain unchecked.
- Release bundle ID `dev.limitlantern.app` is a placeholder; change before the first public release if wanted.

## Blocked
Nothing.
