<p align="center"><img src="docs/icon.png" width="128" alt="Code Fill for iCloud icon"></p>

<h1 align="center">Code Fill for iCloud</h1>

<p align="center"><b>Stop typing the iCloud Passwords code in Firefox.</b><br>
A tiny, private macOS menu bar app that fills in the 6-digit verification code for you.</p>

<p align="center">
  <a href="https://github.com/filippohl785/code-fill-for-icloud/releases/latest"><img src="docs/download-button.svg" height="56" alt="Download for macOS"></a>
</p>

<p align="center">Free and open source · macOS 13 or later · Apple Silicon and Intel<br>
<i>Česky: <a href="README.cs.md">README.cs.md</a></i></p>

<p align="center"><img src="docs/demo.webp" width="800" alt="Firefox asks for the iCloud Passwords code; Code Fill types it in for you"></p>

---

**Does Firefox ask for the iCloud Passwords code every time?** The first time you use the
**iCloud Passwords** extension in a Firefox session, it locks itself and asks for a 6-digit
verification code, which macOS shows on a separate “Enable Password AutoFill for Firefox” card.
After every browser restart, you copy the code by hand.

**Code Fill for iCloud does it for you.** When the card appears, the code is typed into the
extension popup within a fraction of a second.

- ⚡ **Automatic.** The card appears, the code is filled in. Manual fallback: **⌃⌥⌘C**.
- 🔒 **Private.** No screenshots, no clipboard, no tracking. It reads only Apple's own card and
  never stores or logs a code. The only connection is a daily update check with GitHub, which you
  can turn off.
- 🔄 **Updates in one click.** When a new version is out, Code Fill offers it and installs it
  itself, after checking it's signed by this project.
- 🪶 **Light.** No polling: it only reacts to system events. When idle it uses 0 % CPU and about
  9 MB of RAM.
- 🛡️ **Safe by design.** It reads only Apple-signed processes, can only type six digits and only
  into Firefox, and its hardened runtime blocks code injection. See [SECURITY.md](SECURITY.md).
- 🌍 English and Czech UI. macOS 13 Ventura or later, Apple Silicon and Intel.

## Contents

- [Install](#install)
- [First launch](#first-launch)
- [Everyday use](#everyday-use)
- [The menu](#the-menu)
- [Updating](#updating)
- [Uninstalling](#uninstalling)
- [FAQ](#faq)
- [Troubleshooting](#troubleshooting)
- [Privacy & security](#privacy--security)
- [Build from source](#build-from-source)
- [Contributing](#contributing) · [Support](#support) · [Related](#related) · [License](#license)

## Install

1. Download **Code-Fill-for-iCloud-….dmg** from the
   [latest release](https://github.com/filippohl785/code-fill-for-icloud/releases/latest).
2. Open it. In the window that appears, drag **Code Fill for iCloud** onto the **Applications**
   folder next to it.
3. Eject the disk image (the ⏏ button next to it in Finder's sidebar).
4. *(Optional)* Verify the download. See [Verifying a download](SECURITY.md#verifying-a-download).

## First launch

macOS protects you from apps that aren't notarized by Apple. Code Fill is free and open source
and doesn't have a paid Apple certificate, so you confirm it **once**:

1. Double-click **Code Fill for iCloud**. macOS says it can't verify the app. Click **Done**.
2. Open **System Settings → Privacy & Security**, scroll down to *Security* and click
   **Open Anyway** next to Code Fill for iCloud. Confirm with your password or Touch ID.
3. The **welcome window** opens. Click **Open Accessibility Settings** and switch on
   **Code Fill for iCloud**.
4. The window says *Permission granted* and closes itself. Done!

The app now lives in the menu bar as a small **cloud** icon and starts automatically when you log
in.

> **Why Accessibility?** It's the only way for an app to read the code on Apple's card and type it
> into another app. Code Fill uses it only for that. See [Privacy & security](#privacy--security).

## Everyday use

There's nothing to do:

1. In Firefox, click into a login field. The iCloud Passwords popup asks for the code, and macOS
   shows the card with the code.
2. Code Fill types the code into the popup automatically.
3. Once the code is accepted, the cloud icon in the menu bar gets a **check mark**: iCloud
   Passwords is unlocked until you quit Firefox.

If it ever doesn't happen (for example the popup wasn't focused yet), press **⌃⌥⌘C**
(Control + Option + Command + C) while the popup is open.

## The menu

Click the cloud icon in the menu bar:

| Item | What it does |
|---|---|
| Status line | *Unlocked in this Firefox session* (the code was accepted), *Ready — watching the Passwords helper* (Firefox is running), *Ready — waiting for Firefox*, *Auto-fill paused*, or *Needs Accessibility permission* |
| Last: … | The result of the last attempt, e.g. *Code filled in (10:42)* |
| Grant Accessibility Permission… | Only shown while the permission is missing. Asks for it and opens System Settings. |
| Fill In Code Automatically | Turn automatic filling on or off. The hotkey keeps working. |
| Manual fill: ⌃⌥⌘C | Reminder of the hotkey |
| Update to Version …… | Only shown when a newer version is available. Installs it. |
| Open at Login | Start the app when you log in (on by default) |
| Check for Updates… | Checks GitHub for a newer version right now |
| Check for Updates Automatically | Check once a day (on by default) |
| How It Works… | Opens the welcome window again |
| Show Log | Opens the log (it never contains codes) |
| Project on GitHub | Opens this page |
| Quit | Quits the app |

A warning triangle instead of the cloud means the Accessibility permission is missing. A dimmed
cloud means automatic filling is paused.

## Updating

Code Fill checks GitHub once a day. When a new version is out, it asks you:

- **Update** downloads the new version, checks that it is signed by this project and not damaged,
  replaces the app and restarts it. Nothing else to do: no download to open, no **Open Anyway**,
  and the Accessibility permission stays on.
- **Later** reminds you via the menu: **Update to Version …**.
- **What's New** opens the release notes.

You can also choose **Check for Updates…** in the menu at any time, or turn the daily check off.
Every release is signed with the same project certificate, so macOS **keeps the Accessibility
permission** across updates.

> Version 1.0.0 doesn't have the updater yet. To get to a newer version from it, quit Code Fill,
> install the new version from its disk image as above (replace the old app) and open it.

If the signature ever changes (for example when you switch between a downloaded release and an
app you built yourself), Code Fill removes the old, no-longer-valid permission entry itself and
asks again. You then only need to **switch it on** in System Settings.

## Uninstalling

1. Menu bar icon → **Quit Code Fill for iCloud**, then delete the app.
2. System Settings → Privacy & Security → **Accessibility**: remove the entry (−).
3. System Settings → General → **Login Items**: remove it if it is still listed.
4. *(Optional)* delete `~/Library/Logs/CodeFill.log` and run
   `defaults delete io.github.filippohl785.CodeFillForICloud`.

## FAQ

**Why does Firefox ask for the iCloud Passwords code every time?**
That's how Apple's iCloud Passwords extension works: each new Firefox session has to be paired
with macOS again, and the pairing is confirmed with a one-time 6-digit code. So if the iCloud
Passwords extension keeps asking you to enter a verification code after every Firefox restart,
nothing is broken. Code Fill doesn't change that. It just types the code for you, so you never
have to.

**Is it from Apple?**
No. It is an independent open-source project that works *with* iCloud Passwords. It is not
affiliated with Apple or Mozilla.

**Does it work with Chrome, Edge, Brave or Safari?**
It's made for Firefox (including Developer Edition and Nightly). Safari doesn't need it. For
Chromium browsers, see [Related](#related).

**Can it see my passwords?**
No. It never reads Firefox or the extension. It reads only the text of Apple's verification card
and uses only the 6-digit number from it.

**Does it send anything anywhere?**
Nothing about you. Its only connection is the update check: once a day it asks GitHub for the
latest release, a standard web request with no account, cookies or personal data, and downloads
the new version only when you click **Update**. Turn off **Check for Updates Automatically** and
it never connects anywhere. You can check the source yourself: about 1,400 lines of Swift in
[`src/`](src).

**Why does macOS say it can't verify the developer?**
Notarization requires a paid Apple Developer membership. The app is free, so it's signed with the
project's own certificate instead of an Apple-issued one. Every release is built publicly by GitHub Actions, and you can
[verify the download](SECURITY.md#verifying-a-download) or [build it yourself](#build-from-source).

**Does ⌃⌥⌘C clash with other shortcuts?**
It isn't used by macOS or common apps. While Code Fill runs, the shortcut is reserved for it.

**My macOS isn't in English or Czech. Will it work?**
It should. The card is recognized by Apple's Passwords process plus the word “Firefox” and the
code, not by the rest of the wording. The app's own menus are shown in English. If it doesn't
work, please [report it](#troubleshooting).

## Troubleshooting

| Problem | Solution |
|---|---|
| Accessibility is switched on, but the app says it's missing | The entry belongs to a differently signed copy of the app. Remove the entry with **−**, then choose **Grant Accessibility Permission…** in the Code Fill menu (or **Open Accessibility Settings** in its window) and switch the new entry on. |
| The code wasn't filled in automatically | Press **⌃⌥⌘C**. Then check **Show Log**: a line like `auto: card visible but not filled — …` says why. |
| The hotkey only beeps | The log says why: Firefox wasn't in front, or no card with a code was on screen. |
| “Move Code Fill for iCloud to the Applications folder first” | You opened it straight from the disk image or Downloads. Drag it to Applications and open it from there. |
| No cloud icon in the menu bar | The app isn't running (open it from Applications), or the menu bar is full. Try hiding other icons. |

Still stuck? [Open an issue](https://github.com/filippohl785/code-fill-for-icloud/issues/new/choose)
with the relevant log lines.

**Diagnostics** (Terminal needs the Accessibility permission for these):

```
B="/Applications/Code Fill for iCloud.app/Contents/MacOS/CodeFill"
"$B" --find    # finds the card: code + owning process
"$B" --dump    # texts of Apple processes' windows, codes replaced with XXXXXX
```

## Privacy & security

In short:

- **Reads:** only windows of processes signed by Apple, and from them only the verification card.
- **Types:** at most six digits, only while Firefox is in front.
- **Stores:** a few settings and a log without codes.
- **Connects:** only to GitHub, to check for updates (once a day, can be turned off).
- **Never:** screenshots, clipboard, passwords, tracking.
- **Protected:** fake cards from non-Apple apps are rejected, and the hardened runtime blocks code
  injection.

Full details, and how to report a vulnerability privately: **[SECURITY.md](SECURITY.md)**.

## Build from source

You need macOS 13+ and the Xcode Command Line Tools (`xcode-select --install`). No Xcode project,
no dependencies and no paid account are needed.

```
git clone https://github.com/filippohl785/code-fill-for-icloud.git
cd code-fill-for-icloud
./build.sh && scripts/test.sh   # build and run the tests
./build.sh --install            # build, copy to ~/Applications and launch
```

An app you build yourself isn't quarantined, so the **Open Anyway** step is not needed. It is
signed ad-hoc (without the project certificate), so macOS asks for the Accessibility permission
again after each build.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). The most valuable
contribution is a report from a setup where the card isn't recognized.

## Support

Code Fill for iCloud is free and made in my spare time. If it saves you some typing:

- ⭐ **Star the repository**, so more people find it.
- **Tell a friend** who uses iCloud Passwords with Firefox.
- **Report problems and ideas** in [Issues](https://github.com/filippohl785/code-fill-for-icloud/issues).

<!-- sponsor link -->

## Related

Using Chrome or another Chromium browser? See [CodeFiller](https://github.com/EthanPany/codefiller),
a separate project that does the same for Chromium browsers using screen capture and OCR.

## License

[MIT](LICENSE). Code Fill for iCloud is an independent project, not affiliated with or endorsed by
Apple Inc. or Mozilla. iCloud is a trademark of Apple Inc., registered in the U.S. and other
countries. Firefox is a trademark of the Mozilla Foundation.
