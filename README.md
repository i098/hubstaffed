<h1 align="center">Hubstaffed</h1>

<div align="center">

**See today’s project time and control Hubstaff from the macOS menu bar.**

[![CI](https://img.shields.io/github/actions/workflow/status/i098/hubstaffed/ci.yml?branch=main&style=for-the-badge&label=CI)](https://github.com/i098/hubstaffed/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/i098/hubstaffed?style=for-the-badge)](https://github.com/i098/hubstaffed/releases/latest)
[![MIT](https://img.shields.io/badge/license-MIT-167658?style=for-the-badge)](LICENSE)
[![Stars](https://img.shields.io/github/stars/i098/hubstaffed?style=for-the-badge)](https://github.com/i098/hubstaffed/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/i098/hubstaffed?style=for-the-badge&label=updated)](https://github.com/i098/hubstaffed/commits/main)

**[Download for Mac (DMG)](https://github.com/i098/hubstaffed/releases/latest/download/Hubstaffed-arm64.dmg)** · [Install](#install) · [User guide](docs/usage.md) · [Changelog](CHANGELOG.md) · [Contribute](CONTRIBUTING.md)

English · [العربية](docs/i18n/ar.md) · [中文](docs/i18n/zh.md) · [Español](docs/i18n/es.md) · [Français](docs/i18n/fr.md) · [Русский](docs/i18n/ru.md)

<img src="docs/images/settings.png" width="440" alt="Hubstaffed settings with background starts, menu bar controls and tracked hours next to the weekly target">

*Sample week: 24.75 hours tracked toward a 37.5-hour target.*

</div>

Hubstaffed is an independent SwiftUI companion for the official Hubstaff desktop app on Apple silicon Macs.
It uses Hubstaff’s local command-line tool and your existing sign-in.
Hubstaff does not publish or endorse this project.

## Features

- **[Timer](docs/usage.md#timer):** Start in the background or stop from the stopwatch menu. Starting again leaves a running timer alone.
- **[Menu bar](docs/usage.md#hubstaff-icons):** Hide either or both Hubstaff icons. Show a clock, decimal hours or just the stopwatch.
- **[Saved configurations](docs/usage.md#saved-configurations):** Save a setup, restore defaults or open Hubstaffed at login.
- **[Schedule](docs/usage.md#schedule):** Set a reminder or automatic start, an optional stop, weekday limits and independent time offsets.
- **[Weekly target](docs/usage.md#weekly-target):** Compare tracked hours with your target and plan even or randomized daily shifts.
- **[Display Utility](docs/usage.md#display-utility):** Choose click-free pointer movement or automatic acceptance of **Keep Idle Time** after recent keyboard activity.
  Both are off by default.
  The second option can change recorded work time.

## Install

1. On an Apple silicon Mac running macOS 13 or later, install [Hubstaff for Mac](https://hubstaff.com/download) in Applications, sign in and select a project.
2. [Download Hubstaffed-arm64.dmg](https://github.com/i098/hubstaffed/releases/latest/download/Hubstaffed-arm64.dmg).
   No Git, Swift or Xcode required.
3. Open the disk image, drag **Hubstaffed** to **Applications**, then eject the image.
4. Open **Hubstaffed** from Applications and choose **stopwatch → Settings…**.
   New installations hide Hubstaff’s gray menu bar timer and leave all other switches off.

The app is locally signed, not notarized by Apple.
macOS may block the first launch.
See [verification and first launch](setup.md#install-the-dmg) before approving it.

For background starts with Hubstaff hidden from the Dock, use **Open System Settings** to [allow Accessibility](setup.md#accessibility).
Weekly progress uses the active organization or project’s local Hubstaff weekly limit when available.

[Build from source, update or uninstall](setup.md) · [Troubleshooting](SUPPORT.md) · [Permissions and timekeeping](docs/usage.md#display-utility)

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
| [Tests](Tests/) | Offline timer, configuration, weekly progress and pointer safety checks |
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
