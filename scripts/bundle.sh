# Sourced by run.sh and dmg.sh. bundle <app path> <binary> <name> <SwiftPM bin dir> [dev bundle id]
bundle() {
    local app=$1 binary=$2 name=$3 bin=$4
    rm -rf "$app"
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    cp "$binary" "$app/Contents/MacOS/$name"
    cp Resources/AppIcon.icns "$app/Contents/Resources/"
    cp Resources/Info.plist "$app/Contents/"
    local plist="$app/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleName $name" -c "Set :CFBundleExecutable $name" \
        -c "Set :CFBundleDisplayName ${name/LimitLantern/Limit Lantern}" "$plist"
    if [[ -n "${5:-}" ]]; then
        plutil -replace CFBundleIdentifier -string "$5" "$plist"
    fi

    local executable="$app/Contents/MacOS/$name"
    if ! otool -l "$executable" | grep -F 'path @executable_path/../Frameworks ' >/dev/null; then
        install_name_tool -add_rpath @executable_path/../Frameworks "$executable"
    fi
    local framework="$app/Contents/Frameworks/Sparkle.framework"
    ditto "$bin/Sparkle.framework" "$framework"
    cp .build/artifacts/sparkle/Sparkle/LICENSE "$app/Contents/Resources/Sparkle-LICENSE"
    # Sign nested code first. Hardened runtime rejects the ad-hoc framework.
    codesign --force --sign - "$framework"/XPCServices/*.xpc "$framework/Autoupdate" \
        "$framework/Updater.app" "$framework"
}
