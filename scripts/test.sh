#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun swiftc -swift-version 5 -target arm64-apple-macos13.0 \
    Tests/main.swift Sources/Hubstaffed/{settings,utility,configurations,weekly,tracking,progress}.swift \
    Sources/DisplayUtility/KeyboardActivity.swift -o "$work/HubstaffedChecks"
"$work/HubstaffedChecks"
