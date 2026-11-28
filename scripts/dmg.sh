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
    binaries+=("$(swift build "${flags[@]}" --show-bin-path)/LimitLantern")
done

mkdir -p build/release
lipo -create "${binaries[@]}" -output build/release/LimitLantern-universal
bundle build/release/LimitLantern.app build/release/LimitLantern-universal LimitLantern dev.limitlantern.app

version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
cp -R build/release/LimitLantern.app "$staging/"
ln -s /Applications "$staging/Applications"
hdiutil create -volname "Limit Lantern" -srcfolder "$staging" -ov -format UDZO "build/LimitLantern-$version.dmg"
echo "Built build/LimitLantern-$version.dmg"
