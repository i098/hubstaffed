# Architecture

[README](../README.md) · [Setup](../setup.md) · [User guide](usage.md) · [Contributing](../CONTRIBUTING.md)

## Timer and scheduling

[The menu bar app](../Sources/Hubstaffed/main.swift) polls `HubstaffCLI status` every ten seconds on a serial queue.
It updates the visible counter locally between polls and sends `resume` or `stop` for timer changes.
An automatic start can ask the CLI to launch Hubstaff.
All starts check the live status first. If tracking is active or cannot be confirmed, Hubstaffed does not send `resume`.
The official app owns authentication, project selection, time records and network sync.
Hubstaffed does not need a Hubstaff API key.

[Background starts](../Sources/Hubstaffed/tracking.swift) hide only the official app during a start.
The short window guard ends when you choose **Open Hubstaff**.
[Weekly progress](../Sources/Hubstaffed/progress.swift) matches the active project to the current Hubstaff limit period, preferring the organization limit over a project limit.
The total adds only the difference between the live project counter and the synced project counter to the weekly balance.
The organization’s reporting week can differ from the local Monday-based schedule.

[Schedule](../Sources/Hubstaffed/settings.swift) generates local calendar events from a persisted seed, the day and the boundary type.
The same configuration yields the same daily offsets after a restart.
The timer applies only the latest event crossed since its last tick.
The schedule and the next-action preview share the same event list.

## Optional helper

[DisplayUtility](../Sources/Hubstaffed/utility.swift) starts a child process only while tracking and at least one option is enabled.
A stopped or unavailable tracker stops the helper on the next status update.
The helper also checks its parent process.

[KeyboardActivity](../Sources/DisplayUtility/KeyboardActivity.swift) evaluates elapsed input times and pointer cooldowns.
[The worker](../Sources/DisplayUtility/main.swift) checks the target and its ancestors before moving the cursor.
Unrecognized controls or failed checks cause it to skip that target.
Only the separate idle prompt option can invoke a button action in Hubstaff.
It looks for the English **Keep Idle Time** button in the official Hubstaff process.

## Local files

| Location | Purpose |
| --- | --- |
| `local.hubstaffed` user defaults | Schedule, seed, saved configurations, pending icon changes and optional switches |
| `~/Library/LaunchAgents/local.hubstaffed.plist` | Opens the installed app when **Start at login** is enabled |
| `~/Library/Logs/Hubstaffed.log` | Helper starts, access errors, pointer and prompt actions |
| `~/Library/Application Support/Hubstaff/settings.json` | Changes Hubstaff’s native icon location while Hubstaff is closed |
| macOS Control Center menu bar preferences | Hiding both icons uses Hubstaff’s menu-only mode and switches off only its own menu bar entry |
| Hubstaff’s local `Project.xml`, `LimitGroup.xml` and `LimitPeriod.xml` | Read-only weekly totals while Settings is open with the weekly target enabled |

The CLI and the icon setting depend on the installed Hubstaff version.
Treat the official settings file and CLI output as private.
Use [offline tests](../Tests/main.swift) for schedule and destination logic instead of testing against real work sessions.
