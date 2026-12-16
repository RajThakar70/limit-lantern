# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets
(Cursor code kept, hidden).

## Now
- Antigravity + "% left" bars: two worktree delegates building [the plan](plans/2026-12-16-antigravity-and-bars.md) (Track A provider, Track B display).
- Shipped: themed popover, Dashboard, Settings, alerts (Mac and ntfy), DMG pipeline, weekly summary,
  quiet hours, local token counts. 46 tests pass. Open-source items in [task/TASKS.md](task/TASKS.md).

## Next step
When both delegates report: check diff scope, merge A then B into master, run `./scripts/test.sh`
and screenshots in both themes, ask the owner before merging. Afterwards (owner): sign out and back in once, try the DMG.

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- Xcode not installed (deferred).
- "Limit Lantern" trademarks and domain unchecked.
- Release bundle ID `dev.limitlantern.app` is a placeholder; change before the first public release if wanted.

## Blocked
Nothing.
