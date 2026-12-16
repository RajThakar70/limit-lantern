# Releasing Limit Lantern

## Local packaging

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
