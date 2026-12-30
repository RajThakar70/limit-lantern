# Releasing Limit Lantern

## Local packaging

Run `./scripts/dmg.sh` and then `Tests/release-bundle.sh` with the same environment.
The script runs the Swift tests, builds arm64 and x86_64 separately and combines them into
`build/release/Limit Lantern.app`. The DMG and its SHA-256 file go in `build/`.
`VERSION` defaults to `0.0.0`. `BUILD_NUMBER` defaults to the count of commits reachable
from HEAD. Override it only for local tests. Each published build must increase.

Both builds link Sparkle dynamically. `scripts/bundle.sh` embeds the framework and its license,
adds the executable-relative rpath if missing and signs nested code before the caller signs
the app. The dev app never gets an update key.
The release script accepts `SPARKLE_PUBLIC_KEY`. An explicitly empty value omits `SUPublicEDKey`
and disables automatic checks and the popover button. Keyed builds check
https://github.com/RajThakar70/limit-lantern/releases/latest/download/appcast.xml.

## Each release (maintainer)

1. Run `Tests/release-helpers.sh` with OpenSSL 3 or newer on PATH (Apple LibreSSL lacks Ed25519).
   Check `actionlint` and the local package.
2. Tag only after the `test` run on master is green. From current, pushed master tag a new commit,
   for example `git tag v0.2.0 && git push origin v0.2.0`.
3. Watch the [release job](https://github.com/RajThakar70/limit-lantern/actions/workflows/release.yml).
   It checks tag format and ancestry, tests and builds, checks the signing secret against the app key,
   then signs the ZIP and publishes a complete draft with the ZIP, appcast.xml, DMG and .dmg.sha256.
   If a run fails with no steps and "not acquired by Runner", GitHub had no free Mac runner:
   `gh run rerun <id>` later.
4. The Homebrew cask uses the ZIP checksum. Without a tap token the job only warns. A failed tap push leaves
   the release live, so use the **published ZIP** checksum when repairing the cask.
5. Check the [latest release](https://github.com/RajThakar70/limit-lantern/releases/latest),
   feed and tap commit for `Casks/limit-lantern.rb`. On a clean Mac or VM, install from the DMG,
   use Open Anyway, then publish a higher build and verify Check for Updates… installs and relaunches it.
