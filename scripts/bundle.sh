# Sourced by run.sh and dmg.sh. bundle <app path> <binary> <name> <bundle id>
bundle() {
    local app=$1 binary=$2 name=$3 id=$4
    rm -rf "$app"
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    cp "$binary" "$app/Contents/MacOS/$name"
    cp Resources/AppIcon.icns "$app/Contents/Resources/"
    cp Resources/Info.plist "$app/Contents/"
    local plist="$app/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleName $name" -c "Set :CFBundleExecutable $name" \
        -c "Set :CFBundleIdentifier $id" \
        -c "Set :CFBundleDisplayName ${name/LimitLantern/Limit Lantern}" "$plist"
    codesign --force --options runtime --sign - "$app"   # ad-hoc (no paid certificate), hardened runtime
}
