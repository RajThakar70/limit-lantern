#!/bin/bash
# Release pipeline: test, build, package. Result: build/LimitLantern-<version>.dmg
# Not notarized, so macOS asks the user to approve the first launch (see README).
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/bundle.sh

./scripts/test.sh

# Both processor types, so it also runs on Intel Macs.
binaries=()
for arch in arm64 x86_64; do
    flags=(-c release --triple "$arch-apple-macosx15.0" --scratch-path ".build/release-$arch")
    swift build "${flags[@]}"
    bin=$(swift build "${flags[@]}" --show-bin-path)
    binaries+=("$bin/LimitLantern")
done

mkdir -p build/release
lipo -create "${binaries[@]}" -output build/release/LimitLantern-universal
app="build/release/Limit Lantern.app"
bundle "$app" build/release/LimitLantern-universal LimitLantern "$bin"

version=${VERSION:-0.0.0}
build=${BUILD_NUMBER:-$(git rev-list --count HEAD)}
# Public half of the limit-lantern Sparkle key (private: owner's keychain + SPARKLE_ED_PRIVATE_KEY secret).
default_public_key="ZFKzSNQLF8tAQ1gPy/ERcKm/k4bsuPrF5YhjQ07fYdU="
key=${SPARKLE_PUBLIC_KEY-$default_public_key}
plist="$app/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$version" "$plist"
plutil -replace CFBundleVersion -string "$build" "$plist"
plutil -insert SUFeedURL -string https://github.com/RajThakar70/limit-lantern/releases/latest/download/appcast.xml "$plist"
plutil -insert SUEnableAutomaticChecks -bool YES "$plist"
if [[ -n "$key" ]]; then
    plutil -insert SUPublicEDKey -string "$key" "$plist"
fi
codesign --force --sign - "$app"

staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
cp -R "$app" "$staging/"
ln -s /Applications "$staging/Applications"
hdiutil create -volname "Limit Lantern" -srcfolder "$staging" -ov -format UDZO "build/LimitLantern-$version.dmg"
(cd build && shasum -a 256 "LimitLantern-$version.dmg" > "LimitLantern-$version.dmg.sha256")
echo "Built build/LimitLantern-$version.dmg"
