---
type: plan-archive
summary: Finished Limit Lantern stages (S1 to S4, S6), changed decisions and insights
updated: 2026-12-17
---
# Plan archive

## Stages

### S1 · Provider spike and MVP
Goal: G1
Tasks: 3 of 3
Confirmed Claude, Codex and Cursor endpoints ([providers](../notes/providers.md)), built the Swift package menu bar app with in-app `WKWebView` sign-in, free-reset tracking, 30-day JSON history, Mac + ntfy phone alerts and initial security review ([security review](../reports/security-review.md); original plan archived locally).

### S2 · Themed UI and Dashboard
Goal: G1
Tasks: 3 of 3
Built Warm dark and Neon Dracula themes, stacked cards, Dashboard charts, trend marks and the notification bell popover ([UI mock-ups](../design/2026-11-26-ui-mockups-design.md)).

### S3 · Usage extras
Goal: G1
Tasks: 3 of 3
Added quiet hours and 15-minute battery polling, weekly summary card and Monday 9:00 notice, and opt-in token counts from local Claude Code and Codex logs; tested Keychain cookie storage and rejected it for ad-hoc builds (design and plan archived locally).

### S4 · Antigravity provider and limit rows
Goal: G1
Tasks: 5 of 5
Added Antigravity quota via `agy usage --json`, hid Cursor behind `ProviderID.visible`, and built full-width Dashboard `LimitRow` bars with a pace marker and reset pill; kept side-by-side `LimitColumn` in the popover and reverted display wording to "% used" after owner review (design and plan archived locally).

### S6 · Packaging, Sparkle and Homebrew tap
Goal: G2
Tasks: 4 of 4
Adopted bundle ID `io.github.rajthakar70.limitlantern`, universal arm64/x86_64 builds, Sparkle 2 with per-app EdDSA key, tag-triggered GitHub Actions release workflow, and Homebrew cask; published v0.2.0 and v0.2.1 and proved `brew install` plus silent Sparkle update 0.2.0 to 0.2.1 in a clean macOS 26 arm64 VM ([release setup](../setup/release.md)).

## Changed decisions
- 2026-11-28 · App renamed to Limit Lantern · other projects in this space already used the first name · [Decisions](../decisions.md)
- 2026-11-28 · Store cookies in Keychain -> keep cookies in WebKit's store · ad-hoc signed updates lose Keychain access (`-25293`) and prompt after every update · [Decisions](../decisions.md)
- 2026-12-16 · v1 providers Claude, Codex, Cursor -> Claude, Codex, Antigravity (Cursor hidden, code kept) · owner switched to Antigravity and stopped using Cursor · [Decisions](../decisions.md)
- 2026-12-16 · Full-width limit rows in the popover -> keep original side-by-side `LimitColumn` in the popover and use `LimitRow` in the Dashboard only · owner preferred compact columns in the popover · [Decisions](../decisions.md)
- 2026-12-17 · Display "% left" everywhere -> revert to "% used" everywhere (tried 2026-12-16, reverted 2026-12-17) · owner preferred "% used" · [Decisions](../decisions.md)
- 2026-12-17 · Release bundle ID `dev.limitlantern.app` -> `io.github.rajthakar70.limitlantern` · adopted free ad-hoc release setup before any public installs · [Decisions](../decisions.md)

## Insights
- 2026-11-26 · Codex's session cookie alone returns 401; requests must call `GET /api/auth/session` first to get a Bearer `accessToken` · [providers](../notes/providers.md)
- 2026-11-26 · Local CLI logs (`~/.claude/projects` and `~/.codex/sessions`) miss phone, web and other machines, so they can only supply opt-in local token counts, never limit percentages · [providers](../notes/providers.md)
- 2026-11-28 · Ad-hoc signed builds refuse Keychain items saved by an earlier build (status `-25293` with prompts suppressed), so sign-in cookies stay in WebKit's store until paid signing · [security review](../reports/security-review.md)
- 2026-11-28 · Claude Code JSONL logs repeat records heavily (759 repeats among 1,178 checked), so local token counting must deduplicate by message and request · [decisions](../decisions.md)
- 2026-12-17 · Hardened runtime enables library validation, which blocks loading the ad-hoc Sparkle framework, so ad-hoc releases omit hardened runtime · [decisions](../decisions.md)
- 2026-12-17 · Tart's `macos-tahoe-base` arm64 VM proved Homebrew install and silent Sparkle 0.2.0 to 0.2.1 updates, but disables Gatekeeper so Open Anyway still needs a real Mac · [release setup](../setup/release.md)
