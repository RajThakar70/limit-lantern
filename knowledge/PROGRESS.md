---
type: progress
summary: "Current Limit Lantern state: v0.2.4 public with Sparkle updates, Gatekeeper and compliance checks open"
updated: 2026-12-22
---
# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets (Cursor code kept, hidden). [plan](plan/plan.md)

## Now
- G2-S7 · [Release](setup/release.md) v0.2.4 published (2026-12-20; 0.2.3 was skipped after a failed CI build); a VM proved Homebrew install and a silent Sparkle update 0.2.0→0.2.1. Gatekeeper's Open Anyway prompt and DMG install stay open.
- G1-S5 · Claude, Codex and Antigravity show percent used; Max's Fable weekly limit and Fable reset are named (2026-12-20). Dashboard redone from an approved mockup: limits side by side, token and API-value tiles, model use as lines, pace tick back, bars warn near full, limit lines start in the provider colour (2026-12-20). 60 Swift tests pass; every tab and error state checked by off-screen render; the live check for missing `agy` stays open.
- G1-S5 · Popover: window follows the content height (gap under the menu bar), pace tick, new symbols, hover and motion that respects Reduce Motion (2026-12-22). 65 Swift tests pass; look checked off screen.
- G1-S5 · Checks land 5 s after a reset, so "has reset" alerts come within seconds instead of up to 90 s (2026-12-22).
- G3-S8 · Public-release compliance (trademarks, provider terms, brand-icon rules) and safeguards (G3-S9: disclosure, remote kill switch) stay open in [Tasks](task/TASKS.md).

## Next step
- **G2-S7:** release v0.2.5 (owner approved 2026-12-22). `master` is pushed at cb78236 and local release checks pass, but CI never ran: GitHub had no free Mac runners. When the `test` run on `master` is green, tag that commit `v0.2.5`, push the tag, then check the release files, appcast and Homebrew cask and update these notes.
- **G2-S7:** v0.2.4 is public and updates work (2026-12-17). Open: Gatekeeper's Open Anyway prompt is untested (the VM image disables it); try it and a clean DMG install on a real Mac. Releases: push a `vX.Y.Z` tag ([release setup](setup/release.md)).

## Open questions
- "Limit Lantern" trademarks and domain unchecked ([S8](plan/plan.md#s8--legal-trademarks-and-brand-review)).

## Blocked
- **G2-S7** (Gatekeeper Open Anyway and clean DMG install on a real Mac): [Needs you](plan/plan.md#s7--dmg-and-gatekeeper-verification).
- **G3-S8** (trademark check, provider terms and icon brand rules): [Needs you](plan/plan.md#s8--legal-trademarks-and-brand-review).
