---
type: decision
summary: Settled Limit Lantern product, UI, provider, storage and release choices
updated: 2026-12-17
---
# Decisions

## 2026-11-26 · Dark-only stacked cards with two themes
Goals: G1
Design: option A (stacked cards), dark only. Themes: Warm dark (default) and Neon Dracula, picked in Settings.

## 2026-11-28 · App name Limit Lantern
Goals: G1, G3
App name Limit Lantern (renamed 2026-11-28 because other projects in this space used the first name). Files and bundle use `LimitLantern`. The local folder keeps its old name.

## 2026-11-26 · Swift package targeting macOS 15+
Goals: G1, G2
Swift package, so it builds without Xcode. Minimum macOS 15 (macOS has no LTS).

## 2026-11-26 · 30-day JSON history and WebKit cookie persistence
Goals: G1
History in a JSON file, 30 days. No Keychain: cookies persist in WebKit.

## 2026-11-26 · Read-only provider access
Goals: G1, G3
Read-only: never redeem a reset or change anything on a provider account.

## 2026-12-16 · v1 providers: Claude, Codex, Antigravity (Cursor hidden)
Goals: G1
Providers for v1: Claude, Codex, Antigravity (via `agy usage --json`). Cursor hidden, code kept.

## 2026-11-26 · Defer launch at login
Goals: G1
Launch at login: next version.

## 2026-11-26 · Adaptive polling intervals and backoff
Goals: G1
Polling 5 min; 1 min when a limit is 80%+ or about to reset; backoff up to 60 min.

## 2026-11-26 · Burn rate windows restart after a reset
Goals: G1
Burn rate: last hour for hour-based limits, 24 h for weekly/monthly; restarts after a reset.

## 2026-11-26 · Menu bar shows one account or Auto
Goals: G1
Menu bar shows one account: a chosen one, or "Auto" = usage changed most recently.

## 2026-11-26 · Provider icons from installed apps only
Goals: G1, G3
Provider icons come from the installed provider apps; none are bundled.

## 2026-11-26 · Sign-in expiry requires two rejected tries
Goals: G1
A sign-in counts as expired only after two rejected tries, 3 s apart.

## 2026-11-26 · No focus rings in the UI
Goals: G1, G3
No focus rings anywhere. Cost: keyboard users can't see where focus is; revisit before release.

## 2026-12-17 · Display percent used everywhere
Goals: G1
Percentages show what's used, everywhere (owner tried "% left" on 2026-12-16 and went back).

## 2026-11-28 · Neutral trend marks with fill warning
Goals: G1
Trend marks are neutral; only ▲ turns warning color when the limit would fill before resetting.

## 2026-12-16 · Always-open popover cards with side-by-side limit columns
Goals: G1
Popover cards are all open (no expand/collapse) and keep the side-by-side limit columns (owner preferred them to full-width rows, 2026-12-16). Menu bar stays monochrome.

## 2026-11-26 · In-app WebKit sign-in
Goals: G1
Sign-in stays inside the app (the default browser can't hand its session back).

## 2026-11-26 · Free direct download, no App Store
Goals: G2
No App Store and no paid distribution (indie): free DMG or source; open source is acceptable.

## 2026-11-26 · Notification list via bell, no Dashboard tab
Goals: G1
Notification list opens from a bell (popover and Dashboard) or clicking a macOS notification; no tab. It also lists every banked free reset.

## 2026-11-26 · Dashboard chart splits with no alert rule lines
Goals: G1
Dashboard: Codex has limits and models 50/50 with products in the activity row; Claude has limits 70, products 30. No alert rule lines on charts.

## 2026-11-26 · Alert list retention and dev samples
Goals: G1
The list holds alerts raised since 2026-11-26, plus Dev testing samples.

## 2026-11-26 · Separate dev and release builds
Goals: G2
Two builds: LimitLantern-dev (keeps the original bundle ID and its sign-ins) and Limit Lantern for release with separate data. The macOS first-launch warning is accepted.

## 2026-11-26 · Opt-in phone alerts via ntfy over HTTPS
Goals: G1
Phone alerts: ntfy, opt-in, https only, random topic; only alert title and text are sent.

## 2026-11-26 · Matched title bars and default window sizes
Goals: G1
Title bars always match the body; windows open at their default size each time.

## 2026-11-26 · Sign-in window auto-closes on usage fetch
Goals: G1
The sign-in window closes itself once a usage request succeeds.

## 2026-11-28 · MIT open-source license from one clean commit
Goals: G2, G3
Open source under MIT. The public repo starts from one clean commit; earlier history stays local (branch `local-history`, never push it).

## 2026-11-28 · Quiet hours and 15-minute battery polling
Goals: G1
Quiet hours silence Mac and phone but still list alerts. Battery or Low Power Mode: 15 min checks.

## 2026-11-28 · Weekly summary notice on Mondays at 9:00
Goals: G1
Weekly notice from Monday 9:00, once; never on the first run.

## 2026-11-28 · Opt-in local log token counts, no cost
Goals: G1
Token counts: opt-in, from local logs, counts only, this Mac only; provider data stays primary; no cost.

## 2026-11-28 · Keep cookies in WebKit instead of Keychain
Goals: G1, G2
Cookies stay in WebKit's store: Keychain would prompt after every update with ad-hoc signing (tested).

## 2026-11-28 · Defer multiple accounts per provider
Goals: G1
Multiple accounts: later version. When built, each needs its own web data store, plus account IDs in history, alerts and UI, and it can't be tested without a second account.

## 2026-11-28 · Record macOS menu-bar lessons in personal skill
Goals: G1
Lessons from this build live in the personal macOS menu-bar app skill (playbook, pitfalls, starter template) rather than duplicated here.

## 2026-12-17 · Free ad-hoc release setup with Sparkle 2 and Homebrew tap
Goals: G2
Release follows mac-dev-setup (adopted 2026-12-17): bundle ID `io.github.rajthakar70.limitlantern` (replaces `dev.limitlantern.app`; no installs yet); free only, ad-hoc signed, not notarized; no hardened runtime because library validation blocks the ad-hoc Sparkle framework. Sparkle 2 feed on GitHub Releases with this app's own EdDSA key; tag `vX.Y.Z` triggers a release workflow; cask in `RajThakar70/homebrew-tap`; CONTRIBUTING, SECURITY, issue forms; history scanned for secrets. AGENTS.md and CLAUDE.md are published, `.claude/` is ignored (holds local paths). Intel: universal build, not tested on an Intel Mac.

## 2026-12-22 · Popover window follows its content height, not a fixed size
Goals: G1
The content height varies (warnings, reset banner, sign-in state, limits per plan), so a fixed size would leave blank space or need scrolling. The owner also asked for the pace tick in the popover. Provider icons still come only from the installed apps.

## 2026-12-22 · The last wait before a reset ends at the reset
Goals: G1
The next check is the usual interval or 5 s after the nearest reset of a limit in use, whichever is first, so reset alerts are nearly instant. Old numbers after a reset are checked every minute for 15 min. The alert still waits for the provider to report the drop.
