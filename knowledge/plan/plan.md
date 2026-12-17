---
type: plan
summary: Active Limit Lantern plan, three goals and open stages (G1 to G3)
updated: 2026-12-17
---
# Plan

Finished stages are in [archive](archive.md). Tasks are in [TASKS](../task/TASKS.md), tagged by stage.

## G1 · Core tracker and UI
Gap: watch for any false "Sign-in expired" notice, verify Antigravity's missing-CLI message when `agy` is absent, and slim the Dashboard or popover if still cluttered.

### S5 · Live checks and UI polish
Status: active
Design: [UI mock-ups](../design/2026-11-26-ui-mockups-design.md)

#### Needs you
- Confirm Antigravity's missing-CLI message when `agy` is absent and watch for any false "Sign-in expired" alert.
- Decide whether the Dashboard or popover needs further slimming.

## G2 · Public release and auto-updates
Gap: v0.2.1 is published and an arm64 VM proved Homebrew install plus silent Sparkle updates, but Gatekeeper's Open Anyway flow on a real Mac and clean-VM DMG install remain open.

### S7 · DMG and Gatekeeper verification
Status: active

#### Needs you
- Test Gatekeeper's "Open Anyway" prompt on a real Mac (the VM image disables Gatekeeper) and verify installing from the DMG ([release setup](../setup/release.md)).

## G3 · Public-release compliance and safeguards
Gap: trademarks, provider terms review, icon brand rules, first-run unofficial disclosure and a per-provider remote kill switch are still open.

### S8 · Legal, trademarks and brand review
Status: next

#### Needs you
- Check "Limit Lantern" for trademarks and domain availability.
- Review provider consumer terms and brand-icon usage rules ([product notes](../notes/product.md)).

### S9 · Onboarding disclosure and remote kill switch
Status: pending
