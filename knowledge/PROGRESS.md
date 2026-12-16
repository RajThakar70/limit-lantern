# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets
(Cursor code kept, hidden).

## Now
- [Release](notes/release.md) v0.2.0 published by the tag workflow: signed ZIP, DMG + SHA-256, appcast, cask.
- Claude, Codex and Antigravity show percent used. 53 Swift tests pass.

## Next step
v0.2.0 is public (2026-12-17): repo public, vulnerability reporting on, release with ZIP, DMG,
checksum and appcast, cask in the tap. Next: owner's clean-Mac install test, then ship v0.2.1 to
prove a real Sparkle update (TASKS). Releases: push a `vX.Y.Z` tag ([notes](notes/release.md)).

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- "Limit Lantern" trademarks and domain unchecked.

## Blocked
Publication and live update verification await the owner steps.
