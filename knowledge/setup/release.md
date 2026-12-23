---
type: setup
summary: Local DMG packaging, Sparkle/tap setup and GitHub Actions release checklist
updated: 2026-12-23
---
# Releasing Limit Lantern

## Steps

### Local packaging

Run `./scripts/dmg.sh` and then `Tests/release-bundle.sh` with the same environment.
The script runs the Swift tests, builds arm64 and x86_64 separately and combines them into
`build/release/Limit Lantern.app`. The DMG and its SHA-256 file go in `build/`.
`VERSION` defaults to `0.0.0`. `BUILD_NUMBER` defaults to the count of commits reachable
from HEAD. Override it only for local tests. Each published build must increase.

Both builds link Sparkle dynamically. `scripts/bundle.sh` embeds the framework and its license,
adds the executable-relative rpath if missing and signs nested code before the caller signs
the app. See [decisions](../decisions.md) for the signing trade-off. The dev app never gets a key.
The release script accepts `SPARKLE_PUBLIC_KEY`. An explicitly empty value omits `SUPublicEDKey`
and disables automatic checks and the popover button. Keyed builds check
https://github.com/RajThakar70/limit-lantern/releases/latest/download/appcast.xml.

### Owner setup before the first tag

Done 2026-12-17: steps 1–4 completed (public key `ZFKzSNQL…` in `scripts/dmg.sh`, private key in the login
keychain under `limit-lantern`, secret set, backed up in 1Password as `sparkle-limit-lantern-app.key`;
`TAP_TOKEN` from the shared 1Password item "GitHub Personal Access Token"; repo public, v0.2.0 to v0.2.5 released; 0.2.3 skipped).

1. Run `./scripts/test.sh` to fetch Sparkle. From the repo root run
   `.build/artifacts/sparkle/Sparkle/bin/generate_keys --account limit-lantern`.
   Put **only the public key** in `default_public_key` in `scripts/dmg.sh`, then commit it.
   Keep the private key in Keychain under `limit-lantern`. Export a backup outside the repo
   to a private temporary directory, save it in a password manager and set the Actions secret.
   Losing it breaks updates for installed copies.

   ```bash
   keydir=$(mktemp -d)
   .build/artifacts/sparkle/Sparkle/bin/generate_keys --account limit-lantern -x "$keydir/key.txt"
   # Back up the exported key securely before removing it.
   gh secret set SPARKLE_ED_PRIVATE_KEY --repo RajThakar70/limit-lantern < "$keydir/key.txt"
   rm "$keydir/key.txt" && rmdir "$keydir"
   ```
2. Create a [fine-grained token](https://github.com/settings/personal-access-tokens/new)
   for only `RajThakar70/homebrew-tap` with Contents read/write. Set `TAP_TOKEN` in
   [Limit Lantern Actions secrets](https://github.com/RajThakar70/limit-lantern/settings/secrets/actions).
3. Review history, notes, agent instructions, screenshots and provider risks. Run
   `gitleaks git --redact -v .` and `gitleaks dir --redact .`. Resolve any real leaks
   before publishing. Push only `git push origin master`. Never push `local-history`.
4. Make [the repository](https://github.com/RajThakar70/limit-lantern/settings) public,
   set its description and topics, then enable private vulnerability reporting with
   `gh api -X PUT repos/RajThakar70/limit-lantern/private-vulnerability-reporting`.

### Each release

Run `Tests/release-helpers.sh` with OpenSSL 3 or newer on PATH (Apple LibreSSL lacks Ed25519).
Check `actionlint` and the local package. From current, pushed master tag a new commit,
for example `git tag v0.2.0 && git push origin v0.2.0`. Watch the
[release job](https://github.com/RajThakar70/limit-lantern/actions/workflows/release.yml).
It checks tag format and ancestry, tests and builds, checks the secret against the app key,
then signs the ZIP and publishes a complete draft with the ZIP, appcast.xml, DMG and .dmg.sha256.
The cask uses the ZIP checksum. Missing TAP_TOKEN only warns. A failed tap push leaves
the release live, so use the **published ZIP** checksum when repairing the cask.

Tag only after the `test` run on master is green. If a run fails with no steps and "not acquired by Runner",
GitHub had no free Mac runner: `gh run rerun <id>` later.

Check the [latest release](https://github.com/RajThakar70/limit-lantern/releases/latest),
feed and tap commit for `Casks/limit-lantern.rb`. On a clean Mac or VM, install from the DMG,
use Open Anyway, then publish a higher build and verify Check for Updates… installs and relaunches it.

Verified 2026-12-17 in a clean macOS 26 arm64 VM (tart `macos-tahoe-base`): `brew trust` + `brew install`
put v0.2.0 in /Applications and it ran; with automatic updates on, quitting v0.2.0 installed v0.2.1
(build 38) silently, the signature verified and the app relaunched. Not covered: that image disables
Gatekeeper, so the Open Anyway prompt is still untested.
