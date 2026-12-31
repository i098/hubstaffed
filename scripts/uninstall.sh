#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/paths.sh
unload
rm -f "$agent"
rm -rf "$app"
echo 'Removed Hubstaffed. Preferences, logs and the official Hubstaff timer are unchanged.'
