# Set up Hubstaffed

[README](README.md) · [User guide](docs/usage.md) · [Support](SUPPORT.md) · [Contributing](CONTRIBUTING.md)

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
launchctl print "gui/$(id -u)/local.hubstaffed" | grep 'state = running'
```

The installer rebuilds the app, copies it to `~/Applications/Hubstaffed.app` and starts it through `~/Library/LaunchAgents/local.hubstaffed.plist`.
It starts again when you sign in to macOS.
Click the stopwatch and check that it shows your selected project.
If your menu bar hides the stopwatch, open `~/Applications/Hubstaffed.app` again in Finder to bring up Settings.
Open **Settings…** to configure the [schedule](docs/usage.md#schedule).
The interface is in English.

Only the optional [Display Utility](docs/usage.md#display-utility) needs Accessibility access.
For first use, follow the macOS prompt, open **System Settings → Privacy & Security → Accessibility**, and allow the requested Hubstaffed helper if you trust it.
Return to Settings and click **Restart** if the helper stopped.
Do not grant permissions to unrelated apps.

## Update

From the cloned `hubstaffed` directory:

```sh
git pull --ff-only
bash scripts/install.sh
```

Preferences survive an update.
macOS may ask for Accessibility approval again after rebuilding.

## Uninstall

If you want Hubstaff’s original Dock icon back, turn off **Hide Hubstaff from Dock** and wait for any pending change to finish first.
Stop the official timer yourself if you want to end the work session.
From the clone, run:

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
