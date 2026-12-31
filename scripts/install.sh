#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/paths.sh
if [[ ! -x /Applications/Hubstaff.app/Contents/MacOS/HubstaffCLI ]]; then
    echo 'Install Hubstaff in /Applications and sign in first. See setup.md.' >&2
    exit 1
fi
if (( $(sw_vers -productVersion | cut -d. -f1) < 13 )); then
    echo 'Hubstaffed requires macOS 13 or later.' >&2
    exit 1
fi
bash scripts/build.sh
mkdir -p "$HOME/Applications"
unload
ditto .build/Hubstaffed.app "$app"
open "$app"
echo 'Hubstaffed installed. Open the stopwatch in the menu bar.'
