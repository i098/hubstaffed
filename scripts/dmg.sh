#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

bash scripts/build.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/image"
ditto --norsrc --noextattr .build/Hubstaffed.app "$work/image/Hubstaffed.app"
ln -s /Applications "$work/image/Applications"
cp LICENSE "$work/image/LICENSE.txt"

name=Hubstaffed-arm64.dmg
hdiutil create -quiet -volname Hubstaffed -srcfolder "$work/image" -fs HFS+ -format UDZO "$work/$name"
hdiutil verify -quiet "$work/$name"
mv "$work/$name" .build/
cd .build
shasum -a 256 "$name" > "$name.sha256"
echo "Built .build/$name and .build/$name.sha256"
