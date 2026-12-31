<h1 align="center">Hubstaffed</h1>

<div align="center">

**See today’s project time and control Hubstaff from the macOS menu bar.**

[![CI](https://img.shields.io/github/actions/workflow/status/i098/hubstaffed/ci.yml?branch=main&style=for-the-badge&label=CI)](https://github.com/i098/hubstaffed/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/i098/hubstaffed?style=for-the-badge)](https://github.com/i098/hubstaffed/releases/latest)
[![MIT](https://img.shields.io/badge/license-MIT-167658?style=for-the-badge)](LICENSE)
[![Stars](https://img.shields.io/github/stars/i098/hubstaffed?style=for-the-badge)](https://github.com/i098/hubstaffed/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/i098/hubstaffed?style=for-the-badge&label=updated)](https://github.com/i098/hubstaffed/commits/main)

[Install](#install) · [User guide](docs/usage.md) · [Troubleshooting](SUPPORT.md) · [Changelog](CHANGELOG.md) · [Contribute](CONTRIBUTING.md)

English · [العربية](docs/i18n/ar.md) · [中文](docs/i18n/zh.md) · [Español](docs/i18n/es.md) · [Français](docs/i18n/fr.md) · [Русский](docs/i18n/ru.md)

<img src="docs/images/settings.png" width="440" alt="Hubstaffed settings with separate start and stop times, offsets and two optional display controls">

*Scheduling and Display Utility are off until you turn them on.*

</div>

Hubstaffed is an independent SwiftUI companion for the official Hubstaff desktop app on Apple silicon Macs.
It uses Hubstaff’s local command-line tool and your existing sign-in.
Hubstaff does not publish or endorse this project.

## Features

- **[Timer](docs/usage.md#timer):** Start or stop the selected project or task from the stopwatch menu.
- **[Schedule](docs/usage.md#schedule):** Set a reminder or automatic start, an optional stop, weekday limits and independent time offsets.
- **[Display Utility](docs/usage.md#display-utility):** Choose click-free pointer movement or automatic acceptance of **Keep Idle Time** after recent keyboard activity.
  Both are off by default.
  The second option can change recorded work time.

## Install

1. **Check the Mac.** Open **Apple menu → About This Mac**.
   You need an Apple silicon chip and macOS 13 or later.
   See [setup](setup.md) for upgrade steps and terminal checks.
2. **Install Git and Swift.** Run this in Terminal, select **Install**, and wait for Apple’s installer to finish.

   ```sh
   xcode-select --install
   ```

3. **Install [Hubstaff for Mac](https://hubstaff.com/download).** Drag Hubstaff to Applications, open it, sign in and select an authorized project or task.
   Quit other timer wrappers to avoid duplicate schedules.
4. **Build and install Hubstaffed.** No `sudo`, API key, Homebrew or full Xcode download is required.

   ```sh
   git clone https://github.com/i098/hubstaffed.git
   cd hubstaffed
   bash scripts/install.sh
   ```

5. **Open the stopwatch → Settings…** Scheduling starts off.
   Choose **Remind me** for a first run that asks before starting the timer.
   For exact times, set each offset to `0`.

[Verify the installation, update or uninstall](setup.md) · [Permissions and timekeeping](docs/usage.md#display-utility)

## How it works

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/flow-dark.svg">
  <img src="docs/images/flow.svg" width="720" alt="Hubstaffed sends local timer commands through HubstaffCLI to the official Mac app. The official app handles account sync.">
</picture>

[Architecture](docs/architecture.md) covers schedule boundaries, local data and the optional helper.

## Repository layout

| Path | Contents |
| --- | --- |
| [Sources/Hubstaffed](Sources/Hubstaffed/) | Menu bar, schedule, settings and helper lifecycle |
| [Sources/DisplayUtility](Sources/DisplayUtility/) | Keyboard activity checks, pointer safety and idle prompt handling |
| [scripts](scripts/) | Build, install, test and uninstall commands |
| [Tests](Tests/) | Offline schedule and pointer safety checks |
| [docs](docs/) | [Usage](docs/usage.md), [architecture](docs/architecture.md) and [translations](docs/i18n/) |
| [.github](.github/) | macOS CI, issue forms, pull request template and code owners |

## Contribute

From a clone, build and test without installing or signing in:

```sh
bash scripts/build.sh
bash scripts/test.sh
```

Start with [CONTRIBUTING.md](CONTRIBUTING.md) and the [code of conduct](CODE_OF_CONDUCT.md).
[Report security issues privately](SECURITY.md).

## License

The [MIT License](LICENSE) lets you use, change and distribute Hubstaffed with the copyright and license notice intact.
It does not cover Hubstaff’s software or trademarks.
