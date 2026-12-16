#!/bin/bash
# Inspect the bundle made by scripts/dmg.sh with the same version and key overrides.
set -euo pipefail
cd "$(dirname "$0")/.."
app="build/release/Limit Lantern.app"
binary="$app/Contents/MacOS/LimitLantern"
framework="$app/Contents/Frameworks/Sparkle.framework"
plist="$app/Contents/Info.plist"
check() {
    local actual
    actual=$(plutil -extract "$1" raw "$plist")
    [[ "$actual" == "$2" ]] || { echo "Unexpected $1: $actual" >&2; exit 1; }
}
check CFBundleIdentifier io.github.rajthakar70.limitlantern
check CFBundleShortVersionString "${VERSION:-0.0.0}"
check CFBundleVersion "${BUILD_NUMBER:-$(git rev-list --count HEAD)}"
check SUFeedURL https://github.com/RajThakar70/limit-lantern/releases/latest/download/appcast.xml
check SUEnableAutomaticChecks true
if [[ -n "${SPARKLE_PUBLIC_KEY:-}" ]]; then
    check SUPublicEDKey "$SPARKLE_PUBLIC_KEY"
elif [[ "${SPARKLE_PUBLIC_KEY+x}" == x ]] && plutil -extract SUPublicEDKey raw "$plist" >/dev/null 2>&1; then
    echo "An explicitly empty key should disable updates" >&2
    exit 1
fi
for arch in arm64 x86_64; do
    lipo "$binary" -verify_arch "$arch"
    lipo "$framework/Sparkle" -verify_arch "$arch"
    otool -arch "$arch" -l "$binary" | grep -F 'path @executable_path/../Frameworks '
done
codesign --verify --strict --verbose "$app"
codesign -dv --verbose=4 "$app" 2>&1 | grep 'flags=.*(adhoc)'
(cd build && shasum -a 256 -c "LimitLantern-${VERSION:-0.0.0}.dmg.sha256")
