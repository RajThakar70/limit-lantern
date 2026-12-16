# Tasks
<!-- Format: "## YYYY-MM-DD" headings; "- [ ]" open, "- [x] ... (done YYYY-MM-DD)", "- [-] ... (dropped YYYY-MM-DD)". One line per task. -->

Finished work is in `git log`.

## 2026-11-28

### Next
- [ ] Watch for a false "Sign-in expired"; the cause was never reproduced
- [ ] Slim the Dashboard or popover further if the owner finds them cluttered

### Public release (open source, direct download)
- [ ] Review the private repo and its public notes, then make it public
- [ ] First GitHub release with the DMG and its SHA-256 checksum
- [ ] Auto-update: Sparkle with releases on GitHub. Prove a real update of an un-notarized app first;
  with the hardened runtime, library validation must be disabled for it
- [ ] CONTRIBUTING and issue templates
- [ ] Turn on private vulnerability reporting; check the name for trademarks
- [ ] Legal review of provider terms
- [ ] Try installing the DMG in a clean macOS VM (Intel untested by decision)
- [ ] Provider icons: users without those apps see a symbol; check brand usage rules
- [ ] Onboarding with "unofficial, may break" disclosure
- [ ] Remote kill switch per provider

### Next version
- Launch at login
- Multiple accounts per provider (deferred: no second account to test)

### Later
- iOS app (see product.md). ntfy phone alerts are built
- Cursor money values and paid plans (needs a paid account)
- More providers, widgets (needs Xcode), paid features

## 2026-12-17
- [ ] Antigravity shows "Install the Antigravity CLI (agy)" when agy is missing (live numbers confirmed)
