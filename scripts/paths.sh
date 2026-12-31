#!/bin/bash
# Shared by install and uninstall. Never replace an unrelated app or login item.
label=local.hubstaffed
app="$HOME/Applications/Hubstaffed.app"
agent="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$UID"
if [[ $UID == 0 ]]; then
    echo 'Run as the signed-in user, without sudo.' >&2
    exit 1
fi
if [[ -e "$app" && $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") != "$label" ]] ||
   [[ -e "$agent" && $(plutil -extract Label raw "$agent") != "$label" ]]; then
    echo 'Another app or login item already uses this path. Nothing changed.' >&2
    exit 1
fi

unload() {
    if launchctl print "$domain/$label" >/dev/null 2>&1; then
        launchctl bootout "$domain/$label"
    fi
}
