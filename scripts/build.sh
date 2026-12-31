#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $(uname -s) != Darwin || $(uname -m) != arm64 ]] || ! xcrun --find swiftc >/dev/null; then
    echo 'Use an Apple silicon Mac with Command Line Tools. See setup.md.' >&2
    exit 1
fi

app=.build/Hubstaffed.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Helpers"
compiler=(xcrun swiftc -O -swift-version 5 -target arm64-apple-macos13.0)
"${compiler[@]}" Sources/DisplayUtility/*.swift -o "$app/Contents/Helpers/display-utility"
"${compiler[@]}" Sources/Hubstaffed/*.swift -o "$app/Contents/MacOS/hubstaffed"
cp Sources/Hubstaffed/Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
identity=${HUBSTAFFED_SIGN_IDENTITY:--}
codesign --force --sign "$identity" "$app/Contents/Helpers/display-utility"
codesign --force --sign "$identity" "$app"
codesign --verify --deep --strict "$app"
echo "Built $app"
