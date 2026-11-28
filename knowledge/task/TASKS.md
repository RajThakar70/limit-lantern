# Tasks
<!-- Format: "## YYYY-MM-DD" headings; "- [ ]" open, "- [x] ... (done YYYY-MM-DD)", "- [-] ... (dropped YYYY-MM-DD)". One line per task. -->

**(owner)** = needs you. Finished work is in `git log`.

## Check (built, not yet tried by the owner)
- [ ] Sign out and back in after the security change; the sign-in window shows the address
- [ ] Real alerts arrive during normal use
- [ ] Sign-in window closes by itself after signing in
- [ ] Stage Manager shows the app icon (after restarting the Dock)
- [ ] New popover, Dashboard, Settings in both themes
- [ ] Sign-in window has close/minimise and the account updates after closing
- [ ] Charts once real history builds up; product trend from the second day
- [ ] Rearranged Dashboard; free reset details under the bell; Codex model chart
- [ ] Sample alerts all appear

## Later graphs
- [ ] Token counts from local logs (design waiting for approval, specs/)

## Next
- [ ] **(owner)** Decide on cookie storage: Keychain tested, prompts after every update (specs/)
- [ ] Watch for a false "Sign-in expired"; the cause was never reproduced
- [ ] Weekly summary (design waiting for approval, specs/)
- [ ] Slim the Dashboard or popover further if the owner finds them cluttered

## Public release (open source, direct download)
- [ ] **(owner)** Review the private repo and its public notes, then make it public
- [ ] **(owner)** Decide the release bundle ID (never changes after first release)
- [ ] **(owner)** Decide whether to publish AGENTS.md, CLAUDE.md and .claude/
- [ ] First GitHub release with the DMG and its SHA-256 checksum
- [ ] Auto-update: Sparkle with releases on GitHub. Prove a real update of an un-notarized app first;
  with the hardened runtime, library validation must be disabled for it
- [ ] CONTRIBUTING and issue templates
- [ ] **(owner)** Turn on private vulnerability reporting; check the name for trademarks
- [ ] **(owner)** Legal review of provider terms
- [ ] **(owner)** Try installing the DMG; try it on an Intel Mac if available
- [ ] Provider icons: users without those apps see a symbol; check brand usage rules
- [ ] Onboarding with "unofficial, may break" disclosure
- [ ] Remote kill switch per provider
- [ ] Paid signing and notarization: not now

## Next version
- Launch at login
- Multiple accounts per provider (deferred: no second account to test)

## Later
- iOS app (see product.md). ntfy phone alerts are built
- Cursor money values and paid plans (needs a paid account)
- Slower polling on battery, quiet hours (design waiting for approval, specs/)
- More providers, widgets (needs Xcode), paid features
