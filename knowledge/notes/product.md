---
type: note
summary: Product scope, unofficial-API risks, distribution and phone/watch ideas
updated: 2026-12-17
module: product
---
# Product

Shows how much of each AI subscription is used, when limits reset, which free resets are banked and
when they expire, and warns before a limit is hit. Free for now; paid features may come later.
Inspiration: https://amirhayek.dev/ClaudeUsage/

## Risk (not legal advice)
- Usage tracking is unofficial. Web endpoints and Antigravity CLI output can change or stop working.
- Consumer terms restrict automated access, so a public release needs legal review.
- Mitigations: read-only, gentle polling, everything local, no telemetry, remote kill switch,
  clear disclosure, remove a provider if asked.
- Distribution: free universal ZIP and DMG, plus a Homebrew cask. See [release notes](../setup/release.md).

## Phone and watch (idea, not decided)
- Free: the Mac posts alerts to a push service (ntfy: free, open source, self-hostable). The watch
  mirrors the phone. Needs the Mac awake; alert text passes through that service.
- iOS app fetching itself: iOS decides when background refresh runs, so alerts can be late by hours.
  A free Apple ID install expires after 7 days; TestFlight or App Store need the paid program.
- Mac-to-iPhone through iCloud push: needs the paid program.
- A server holding users' sessions: rejected (security and terms risk).
