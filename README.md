# update-ios-dev-apps

<img src="share/update-ios-dev-apps/AppIcon.png" width="96" align="right" alt="Update iOS Dev Apps icon">

Keeps the iOS apps you build yourself from expiring.

If you install your own apps on your iPhone or iPad from Xcode with a **free Apple ID** (a "Personal Team"), Apple's provisioning profile for each app expires after **7 days**. After that the app won't open until you plug in and press Run in Xcode again.

`update-ios-dev-apps` does that for you, in the background, for every app you make:

- It finds the Xcode projects in a folder you choose (for example `~/Developer`).
- It checks which of those apps are actually installed on your iPhone or iPad.
- About 3 days before an app's profile expires, it gets a fresh profile from Apple, rebuilds the app and reinstalls it over the old copy, without a cable. App data is kept.
- It shows a notification when it's done (*"iOS dev apps updated: Striplight good for 7 more days"*) or if something needs your attention.

You don't need any setup per app. When you make a new app and install it from Xcode once, it's picked up automatically.

## Requirements

- A Mac with **Xcode 15 or later**, signed in to your Apple ID (Xcode › Settings › Accounts).
- An iPhone or iPad that you've run an app on from Xcode at least once. For cable-free updates, turn on **Connect via network** for it in Xcode › Window › Devices and Simulators.
- Your projects signed with your team: Xcode › your target › Signing & Capabilities › Team.

## Install

There are three ways to install it. All three end with the same `update-ios-dev-apps setup` step.

### Option 1: Homebrew (recommended if you use Homebrew)

```sh
brew tap amirabdullahi1/update-ios-dev-apps https://github.com/amirabdullahi1/update-ios-dev-apps
brew trust --formula amirabdullahi1/update-ios-dev-apps/update-ios-dev-apps
brew install update-ios-dev-apps
update-ios-dev-apps setup
```

Recent Homebrew versions refuse formulas from third-party taps until you trust them, which is what the `brew trust` line does. It only trusts this one formula. Update later with `brew upgrade update-ios-dev-apps`. This repository doubles as its own Homebrew "tap", and the formula lives in [`Formula/`](Formula/update-ios-dev-apps.rb). To try the newest unreleased code, use `brew install --HEAD update-ios-dev-apps`.

### Option 2: One-line installer (no Homebrew needed)

```sh
curl -fsSL https://raw.githubusercontent.com/amirabdullahi1/update-ios-dev-apps/main/install.sh | bash
```

This downloads the tool to `~/.local/share/update-ios-dev-apps`, puts the command in `~/.local/bin`, and starts setup. Read [`install.sh`](install.sh) first if you like. It's short.

If `~/.local/bin` isn't on your PATH yet, the installer adds it to your shell's startup file (`~/.zshrc`, `~/.bash_profile`, or a file in `~/.config/fish/conf.d/`). It adds this one marked line:

```sh
# Added by the update-ios-dev-apps installer
export PATH="$HOME/.local/bin:$PATH"
```

Open a new Terminal window afterwards to use the `update-ios-dev-apps` command. If you'd rather edit the file yourself, add `--no-modify-path` (with curl: `… | bash -s -- --no-modify-path`). Uninstalling removes the line again.

### Option 3: Clone the repository

```sh
git clone https://github.com/amirabdullahi1/update-ios-dev-apps.git
cd update-ios-dev-apps
./install.sh
```

This is the same as option 2, including the PATH step and `--no-modify-path`, but it uses your local copy. Afterwards you can delete the clone.

| | Homebrew | One-line installer | Clone |
|---|---|---|---|
| Needs Homebrew | yes | no | no |
| Updating | `brew upgrade` | run the line again | `git pull && ./install.sh` |
| Removing | `update-ios-dev-apps uninstall --purge && brew uninstall update-ios-dev-apps` | `curl -fsSL …/install.sh \| bash -s -- --uninstall` | `./install.sh --uninstall` |

## Setup

```sh
update-ios-dev-apps setup
```

Setup asks three questions, with the answers it detected already filled in:

1. **Projects folder**: where your Xcode projects live. It searches 3 levels deep.
2. **Team ID(s)**: read from your projects' signing settings.
3. **Device(s)**: your paired iPhones and iPads.

Then it:

- writes `~/.config/update-ios-dev-apps/config`
- creates a small helper app, `~/Applications/Update iOS Dev Apps.app`
- starts a background job that checks every 6 hours and at login

**macOS will ask for permission once.** Click **Allow** on both prompts:

- *"Update iOS Dev Apps" would like to access files in your Desktop folder*. This only appears if your projects are in Desktop, Documents or Downloads.
- *"Update iOS Dev Apps" would like to send notifications*.

If you'd rather skip the questions:

```sh
update-ios-dev-apps setup --projects-dir ~/Developer --team ABCDE12345 --device 00008150-0000123456789ABC --yes
```

## Everyday use

You don't need to do anything. To check on it or update right away:

```sh
update-ios-dev-apps status            # config, background job, each app's expiry date
update-ios-dev-apps run --force       # update every installed app now
update-ios-dev-apps run --dry-run     # show what would happen, change nothing
update-ios-dev-apps logs              # last 50 log lines (logs -f to follow)
```

## When Xcode asks you to sign in again

Getting a new profile is the one step that talks to Apple, and it uses the Apple ID that Xcode is signed in to. Apple ends that sign-in from time to time, for example when you change your password. When that happens you get this notification:

> **iOS dev app update failed**: Sign in again in Xcode > Settings > Accounts

Open Xcode › Settings › Accounts, sign in, and run `update-ios-dev-apps run --force` (or wait for the next check). Because renewals start 3 days early, you have days of warning before any app stops working. A failed renewal never makes things worse: the old profile is put back, and the app keeps working until its original expiry date.

**Why this can't be automated:** signing in needs your password and a two-factor code. Xcode has no supported way to sign in from a script. App Store Connect API keys can sign without a login, but they require the paid Apple Developer Program, and with that you don't have the 7-day limit anyway.

## Configuration

`~/.config/update-ios-dev-apps/config` is a plain shell file:

```sh
PROJECTS_DIR="/Users/you/Developer"
TEAM_IDS="ABCDE12345"            # space-separated
DEVICE_IDS="00008150-..."        # space-separated
RENEW_WHEN_HOURS_LEFT=72         # renew with 3 days left (free profiles last 168 hours)
FORCE_RENEW_MIN_AGE_HOURS=12     # 'run --force' gets a new profile only if the current one is older
CHECK_EVERY_HOURS=6
SEARCH_DEPTH=3
CONFIGURATION="Debug"
```

After editing it, run `update-ios-dev-apps setup --yes` to apply the changes. That's needed for `CHECK_EVERY_HOURS` in particular.

## How it works

```
launchd (every 6 h, at login)
  └─ opens  ~/Applications/Update iOS Dev Apps.app          (helper app)
       └─ runs  update-ios-dev-apps run
            ├─ which devices are reachable, and what's installed on them   (xcrun devicectl)
            ├─ for each project signed with your team that is installed:
            │    ├─ profile expires in < 72 h?  no → skip
            │    ├─ move the old profile aside so Xcode must request a new one
            │    ├─ xcodebuild -allowProvisioningUpdates build              (new 7-day profile)
            │    └─ xcrun devicectl device install app                      (data kept)
            └─ notification, posted by the helper app
```

Some details:

- **Why it removes the old profile:** Xcode reuses a cached profile for as long as it's valid. Rebuilding alone would reinstall the app with the *same* expiry date. Moving the cached profile aside makes Xcode fetch a fresh one. If the build fails, the old profile is put back.
- **Why there's a helper app:** macOS doesn't let a background shell script read protected folders like Desktop and Documents, but you can grant that access to an app. Notifications posted by the app also show its own name and icon instead of Script Editor's.
- **Where things are kept:** builds go in `~/Library/Caches/update-ios-dev-apps/`, so your projects' own build folders are left alone. The log is `~/Library/Logs/update-ios-dev-apps.log`.

## Limits and good to know

- **Free accounts can have only 3 of your own apps installed on a device at once.** That's Apple's limit, so the tool can't change it.
- Your Mac must be **awake and logged in**, and the device must be on the **same Wi-Fi** or plugged in, at least once in the 3 days before an expiry. With a check every 6 hours, that's about 12 chances.
- It uses one scheme per project: the one named like the project, otherwise the first. It prefers a `.xcworkspace` sitting next to the project (CocoaPods). Apps that are only a Swift package, with no `.xcodeproj`, aren't supported.
- It doesn't touch App Store or TestFlight apps. It only handles apps whose bundle ID matches one of your projects.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `Installed dev apps found: 0` | Check the projects folder and team in `status`. If your projects are in Desktop/Documents, allow access in System Settings › Privacy & Security › Files and Folders › Update iOS Dev Apps. |
| `No device reachable right now` | Unlock the device and put it on the same Wi-Fi as the Mac, or plug it in. Make sure **Connect via network** is on in Xcode's Devices window. |
| Notification says to sign in again | See [above](#when-xcode-asks-you-to-sign-in-again). |
| Build failed for another reason | Open the build log named in `logs`. Usually the project doesn't build in Xcode either. Fix it there first. |
| No notifications | System Settings › Notifications › Update iOS Dev Apps › Allow Notifications. |
| Notification shows an old icon | macOS caches notification icons. Logging out and back in usually clears it. |

## Uninstall

```sh
update-ios-dev-apps uninstall           # stop the job, remove the helper app and caches (keeps config + log)
update-ios-dev-apps uninstall --purge   # …and the config and log
```

Then remove the command itself. Use `brew uninstall update-ios-dev-apps` for Homebrew, or `./install.sh --uninstall` for the other two options. `--uninstall` also does the `uninstall --purge` step and removes the PATH line the installer added. Apps already on your devices stay there and expire on their usual date.

## Icon

The icon is drawn in code by [`tools/render-icon.swift`](tools/render-icon.swift). To change it, edit that file or replace `share/update-ios-dev-apps/AppIcon.png` with any 1024×1024 PNG, then run `update-ios-dev-apps setup --yes`.

## License

[MIT](LICENSE)

Apple, iPhone, iPad, Xcode and macOS are trademarks of Apple Inc. This project is not affiliated with or endorsed by Apple.
