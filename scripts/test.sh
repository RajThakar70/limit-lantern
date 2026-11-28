#!/bin/bash
# `swift test` that also works with only the Command Line Tools installed.
set -euo pipefail
cd "$(dirname "$0")/.."
dev=/Library/Developer/CommandLineTools/Library/Developer
if [[ "$(xcode-select -p)" == /Library/Developer/CommandLineTools ]]; then
    swift test -Xswiftc -F -Xswiftc "$dev/Frameworks" \
        -Xlinker -rpath -Xlinker "$dev/Frameworks" \
        -Xlinker -rpath -Xlinker "$dev/usr/lib"
else
    swift test
fi
