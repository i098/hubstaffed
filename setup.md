# Set up Hubstaffed

[README](README.md) · [User guide](docs/usage.md) · [Support](SUPPORT.md) · [Contributing](CONTRIBUTING.md)

## Install the DMG

1. Check for an Apple silicon chip and macOS 13 or later in **Apple menu → About This Mac**.
   [Install Hubstaff](#3-install-the-official-hubstaff-desktop-app) and sign in.
   You can skip the command-line tools and build steps.
2. Download [Hubstaffed-arm64.dmg](https://github.com/i098/hubstaffed/releases/latest/download/Hubstaffed-arm64.dmg) and [its checksum](https://github.com/i098/hubstaffed/releases/latest/download/Hubstaffed-arm64.dmg.sha256) from the same [release](https://github.com/i098/hubstaffed/releases/latest).
   To check the download, run these commands in Terminal:

   ```sh
   cd ~/Downloads
   shasum -a 256 -c Hubstaffed-arm64.dmg.sha256
   ```

   Expect `Hubstaffed-arm64.dmg: OK`.
   A mismatch means you should stop and download both files again.
   A checksum checks file integrity, not the developer’s identity.
3. Quit any other timer companion.
   If switching from the source installer, run `bash scripts/uninstall.sh` in your old clone first to remove its login agent.
4. Open the DMG, drag **Hubstaffed** onto **Applications**, then eject the disk image.
   Open Hubstaffed from Applications.
5. The app has an ad hoc signature, not an Apple Developer ID or notarization.
   If macOS cannot verify the developer, review [Apple’s instructions](https://support.apple.com/en-us/102445).
   Only if you trust the release, use **System Settings → Privacy & Security → Open Anyway** for Hubstaffed.
   Do not proceed if macOS warns of malware or damaged software.
6. Click the stopwatch and choose **Settings…**.
   For automatic startup, enable **Start at login**.
   To reuse a setup, see [Saved configurations](docs/usage.md#saved-configurations).

To update, quit Hubstaffed and replace the app with the copy from the new DMG.
To uninstall, turn off **Start at login**, quit Hubstaffed and move the app to Trash.
Neither action stops the official Hubstaff timer.

## Build from source

Run the commands in Terminal, one block at a time, from your normal macOS account.
Do not use `sudo`.
If you only want to build or test, skip steps 3 and 5.

## 1. Check the Mac

```sh
uname -m
sw_vers -productVersion
```

Use an Apple silicon Mac (`arm64`) running macOS 13 or newer.
If About This Mac lists an Apple chip but Terminal reports `x86_64`, turn off **Open using Rosetta** in Terminal’s Finder **Get Info** panel and reopen Terminal.
On an older system, open **System Settings → General → Software Update** or **System Preferences → Software Update** and install a compatible macOS upgrade.
Intel Macs are not supported by the build scripts.

## 2. Install Git, Swift and the macOS SDK

Apple’s Command Line Tools include all three.
Run:

```sh
xcode-select --install
```

Click **Install** in the dialog, accept the terms and wait for it to finish.
If the tools are already installed, continue with these checks:

```sh
xcode-select -p
git --version
xcrun swiftc --version
xcrun --show-sdk-path
```

Expect a developer directory, Git and Swift versions, and an SDK path.
If a tool is missing, install Command Line Tools updates from **Software Update**.
Full Xcode also works if it is already installed and selected.
No package manager or third-party Swift libraries are required.

## 3. Install the official Hubstaff desktop app

1. Download the Mac installer from [Hubstaff](https://hubstaff.com/download).
2. Open the download and drag **Hubstaff** into **Applications**.
3. Open `/Applications/Hubstaff.app`, sign in and select a project or task where you can track time.
   If you have no project, ask your organization to grant access.
4. Leave Hubstaff open and check the local connection:

   ```sh
   /Applications/Hubstaff.app/Contents/MacOS/HubstaffCLI status
   ```

   Look for `tracking` and `active_project` in the result.
   The output may identify your work.
   Do not paste it into an issue.

## 4. Download, build and test

```sh
git clone https://github.com/i098/hubstaffed.git
cd hubstaffed
bash scripts/build.sh
bash scripts/test.sh
```

The build creates `.build/Hubstaffed.app` and verifies its local ad hoc signature.
This is a source build, not a notarized download.
The tests use a separate preferences domain and do not issue live Hubstaff commands.

## 5. Install and verify

Quit any older timer companion first, including a copy launched from `.build`.
Keep the official Hubstaff app open.

```sh
bash scripts/install.sh
pgrep -x hubstaffed
```

The installer rebuilds the app, copies it to `~/Applications/Hubstaffed.app` and opens it.
To start it automatically when you sign in to macOS, turn on **Start at login**.
Click the stopwatch and check that it shows your selected project.
If your menu bar hides the stopwatch, open `~/Applications/Hubstaffed.app` again in Finder to bring up Settings.
Open **Settings…** to configure the [schedule](docs/usage.md#schedule).
The interface is in English.

## Accessibility

Accessibility lets Hubstaffed hide the window on start even when Hubstaff has no Dock icon.
It also lets Hubstaffed change **Menu Bar Controls** automatically and run the optional [Display Utility](docs/usage.md#display-utility).
You can use the basic timer and view weekly progress without granting access.

1. Click **Open System Settings** beside the feature that needs access.
   macOS opens **Privacy & Security → Accessibility** or **System & App Protection Override** on macOS 27.
2. Allow **Hubstaffed** only if you trust it. This permission lets apps control other apps on your Mac.
   If it is missing, click **Show in Finder** to locate your installed app and add it with **+**.
3. Return to Hubstaffed to retry, or click **Check Again**.

<img src="docs/images/accessibility.png" width="440" alt="The permission prompt with Open System Settings, Show in Finder and Check Again">

If macOS still denies access even though the app appears in the list, the entry may refer to a different copy or an older signature.
Remove only the stale Hubstaffed entry, then use **Show in Finder** to add the copy you are running.
The downloadable build is ad hoc signed, so a new version may need approval again.

For local builds, you can reuse your own valid Mac signing identity across updates:
```sh
HUBSTAFFED_SIGN_IDENTITY="Apple Development" bash scripts/install.sh
```
Use the same identity each time. The first switch to a different signing identity needs a new approval.

## Update a source installation

Quit Hubstaffed, then run these commands from the cloned `hubstaffed` directory:

```sh
git pull --ff-only
bash scripts/install.sh
```

Preferences survive an update.
macOS may ask for Accessibility approval again after rebuilding.

## Uninstall a source installation

To restore both official icons, turn off both hide switches under **General** and wait for any pending change to finish first.
Stop the official timer yourself if you want to end the work session.
Quit Hubstaffed, then run these commands from the clone:

```sh
bash scripts/uninstall.sh
```

This removes the installed companion and login agent, not the clone, Hubstaff, preferences or logs.
To also remove saved Hubstaffed settings and its log, run the following only after uninstalling:

```sh
defaults delete local.hubstaffed
rm -f "$HOME/Library/Logs/Hubstaffed.log"
```

For a missing stopwatch or connection problems, see [Support](SUPPORT.md).
