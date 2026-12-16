#!/bin/bash
# Development build: build/LimitLantern-dev.app, then launch it. Has its own sign-ins and data,
# so it can sit beside an installed LimitLantern.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/bundle.sh
swift build
app=build/LimitLantern-dev.app
# The ID is the one used since the start, so existing sign-ins carry on.
pkill -x LimitLantern-dev || true
bin=$(swift build --show-bin-path)
bundle "$app" "$bin/LimitLantern" LimitLantern-dev "$bin" dev.llmusagetracker.app
codesign --force --sign - "$app"
# Tell macOS about the rebuilt app, so Dock and Stage Manager don't keep an old icon.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app"
open "$app"
