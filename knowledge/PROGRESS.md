---
type: progress
summary: "Current Limit Lantern state: v0.2.1 public with Sparkle updates, Gatekeeper and compliance checks open"
updated: 2026-12-20
---
# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Antigravity usage and free resets (Cursor code kept, hidden). [plan](plan/plan.md)

## Now
- G2-S7 · [Release](setup/release.md) v0.2.1 published; a VM proved Homebrew install and a silent Sparkle update 0.2.0→0.2.1. Gatekeeper's Open Anyway prompt and DMG install stay open.
- G1-S5 · Claude, Codex and Antigravity show percent used; Max's Fable weekly limit and Fable reset are named (2026-12-20). Dashboard: a colour per limit line, token and API-value tiles, Tokens/Cost switch (2026-12-20). 59 Swift tests pass; live checks for missing `agy` and false sign-in expiry stay open.
- G3-S8 · Public-release compliance (trademarks, provider terms, brand-icon rules) and safeguards (G3-S9: disclosure, remote kill switch) stay open in [Tasks](task/TASKS.md).

## Next step
- **G2-S7:** v0.2.1 is public and updates work (2026-12-17). Open: Gatekeeper's Open Anyway prompt is untested (the VM image disables it); try it and a clean DMG install on a real Mac. Releases: push a `vX.Y.Z` tag ([release setup](setup/release.md)).

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix ([S5](plan/plan.md#s5--live-checks-and-ui-polish)).
- "Limit Lantern" trademarks and domain unchecked ([S8](plan/plan.md#s8--legal-trademarks-and-brand-review)).

## Blocked
- **G2-S7** (Gatekeeper Open Anyway and clean DMG install on a real Mac): [Needs you](plan/plan.md#s7--dmg-and-gatekeeper-verification).
- **G3-S8** (trademark check, provider terms and icon brand rules): [Needs you](plan/plan.md#s8--legal-trademarks-and-brand-review).
