# Decisions

- Design: option A (stacked cards), dark only. Themes: Warm dark (default) and Neon Dracula,
  picked in Settings.
- App name Limit Lantern (was Headroom; renamed 2026-11-28 because other projects in this space use that
  name). Files and bundle use `LimitLantern`. The local folder keeps its old name.
- Swift package, so it builds without Xcode. Minimum macOS 15 (macOS has no LTS).
- History in a JSON file, 30 days. No Keychain: cookies persist in WebKit.
- Read-only: never redeem a reset or change anything on a provider account.
- Providers for v1: Claude, Codex, Antigravity (via `agy usage --json`). Cursor hidden, code kept.
- Launch at login: next version.
- Polling 5 min; 1 min when a limit is 80%+ or about to reset; backoff up to 60 min.
- Burn rate: last hour for hour-based limits, 24 h for weekly/monthly; restarts after a reset.
- Menu bar shows one account: a chosen one, or "Auto" = usage changed most recently.
- Provider icons come from the installed provider apps; none are bundled.
- A sign-in counts as expired only after two rejected tries, 3 s apart.
- No focus rings anywhere. Cost: keyboard users can't see where focus is; revisit before release.
- Percentages show what's used, everywhere (owner tried "% left" on 2026-12-16 and went back).
- Trend marks are neutral; only ▲ turns warning color when the limit would fill before resetting.
- Popover cards are all open (no expand/collapse) and keep the side-by-side limit columns (owner
  preferred them to full-width rows, 2026-12-16). Menu bar stays monochrome.
- Sign-in stays inside the app (the default browser can't hand its session back).
- No App Store and no paid distribution (indie): free DMG or source; open source is acceptable.
- Notification list opens from a bell (popover and Dashboard) or clicking a macOS notification; no
  tab. It also lists every banked free reset.
- Dashboard: Codex has limits and models 50/50 with products in the activity row; Claude has limits 70,
  products 30. No alert rule lines on charts.
- The list holds alerts raised since 2026-11-26, plus Dev testing samples.
- Two builds: LimitLantern-dev (keeps the original bundle ID and its sign-ins) and Limit Lantern for release
  with separate data. The macOS first-launch warning is accepted.
- Phone alerts: ntfy, opt-in, https only, random topic; only alert title and text are sent.
- Title bars always match the body; windows open at their default size each time.
- The sign-in window closes itself once a usage request succeeds.
- Open source under MIT. The public repo starts from one clean commit; earlier history stays local
  (branch `local-history`, never push it).
- Quiet hours silence Mac and phone but still list alerts. Battery or Low Power Mode: 15 min checks.
- Weekly notice from Monday 9:00, once; never on the first run.
- Token counts: opt-in, from local logs, counts only, this Mac only; provider data stays primary; no cost.
- Cookies stay in WebKit's store: Keychain would prompt after every update with ad-hoc signing (tested).
- Multiple accounts: later version. When built, each needs its own web data store, plus
  account IDs in history, alerts and UI, and it can't be tested without a second account.
- Lessons from this build live in the personal skill `~/.claude/skills/macos-menubar-app/` (playbook,
  pitfalls, starter template). Add new macOS pitfalls there.
- Release follows mac-dev-setup (adopted 2026-12-17): bundle ID `io.github.rajthakar70.limitlantern`
  (replaces `dev.limitlantern.app`; no installs yet); free only, ad-hoc signed, not notarized;
  no hardened runtime because library validation blocks the ad-hoc Sparkle framework.
  Sparkle 2 feed on GitHub Releases with this app's own EdDSA key; tag `vX.Y.Z` triggers a release
  workflow; cask in `RajThakar70/homebrew-tap`; CONTRIBUTING, SECURITY, issue forms; history scanned for
  secrets. AGENTS.md and CLAUDE.md are published, `.claude/` is ignored (holds local paths).
  Intel: universal build, not tested on an Intel Mac.
