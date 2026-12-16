# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets
(Cursor code kept, hidden).

## Now
- Universal [release build](notes/release.md) with optional Sparkle and DMG checksum works locally.
- Tag workflow and cask prepared locally. ZIP signing verified with a disposable test key.
- Public docs and issue forms ready. Gitleaks found only two ignored Graphify cache hashes.
- Claude, Codex and Antigravity show percent used. 53 Swift tests pass.

## Next step
Owner to follow the [release checklist](notes/release.md#owner-setup-before-the-first-tag).
Sparkle key made and `SPARKLE_ED_PRIVATE_KEY` set (2026-12-17), backed up in 1Password. Left: TAP_TOKEN,
going public (owner deferred), vulnerability reporting, tag v0.2.0.
Ask before every push, secret, visibility change or tag.

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- "Limit Lantern" trademarks and domain unchecked.

## Blocked
Publication and live update verification await the owner steps.
