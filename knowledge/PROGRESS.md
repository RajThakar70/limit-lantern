# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets
(Cursor code kept, hidden).

## Now
- Release 0.2.0 DMG built locally (not published): Antigravity via `agy usage --json`, Cursor hidden,
  "% used" everywhere, popover columns, Dashboard rows with pace marker. 52 tests pass.
- Release setup decided (see decisions.md, "Release follows mac-dev-setup"); nothing built yet.

## Next step
New session: write a reusable personal skill for releasing macOS apps (from mac-dev-setup's release
pipeline), then apply it here: bundle ID, Sparkle, tag workflow, cask, open-source files, secret scan.
Ask before every push, secret, visibility change or tag.

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- Xcode not installed (deferred).
- "Limit Lantern" trademarks and domain unchecked.

## Blocked
Nothing.
