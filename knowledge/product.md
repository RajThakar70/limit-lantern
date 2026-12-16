# Product

Shows how much of each AI subscription is used, when limits reset, which free resets are banked and
when they expire, and warns before a limit is hit. Free for now; paid features may come later.
Inspiration: https://amirhayek.dev/ClaudeUsage/

## Risk (not legal advice)
- Usage tracking is unofficial. Web endpoints and Antigravity CLI output can change or stop working.
- Consumer terms restrict automated access, so a public release needs legal review.
- Mitigations: read-only, gentle polling, everything local, no telemetry, remote kill switch,
  clear disclosure, remove a provider if asked.
- Distribution: direct download, not the Mac App Store. Options:
  - Zip of the current build: free; macOS blocks it until the user chooses "Open Anyway".
  - Developer ID plus notarization (paid Apple Developer account, about US$99 a year): opens normally.
    Recommended for anyone but friends. Sparkle for updates; Homebrew cask optional.
  - Source only: users build it with `scripts/run.sh` (needs Command Line Tools).
  - The build is currently Apple Silicon only.

## Phone and watch (idea, not decided)
- Free: the Mac posts alerts to a push service (ntfy: free, open source, self-hostable). The watch
  mirrors the phone. Needs the Mac awake; alert text passes through that service.
- iOS app fetching itself: iOS decides when background refresh runs, so alerts can be late by hours.
  A free Apple ID install expires after 7 days; TestFlight or App Store need the paid program.
- Mac-to-iPhone through iCloud push: needs the paid program.
- A server holding users' sessions: rejected (security and terms risk).
