<p align="center"><img src="docs/icon.png" width="128" alt="Code Fill for iCloud icon"></p>

# Code Fill for iCloud

**Stop typing the iCloud Passwords code in Firefox.**

The first time you use the iCloud Passwords
extension in a Firefox session, it asks for a 6-digit verification code, which macOS shows on a
separate “Enable Password AutoFill for Firefox” card. Code Fill reads that code and types it into
the extension popup for you, automatically.

*Česky: [README.cs.md](README.cs.md)*

- **Automatic.** The card appears, the code is filled in. Manual fallback: **⌃⌥⌘C**.
- **Private.** Everything stays on your Mac: no network access, no screenshots, no OCR. It reads
  nothing but the card, and the log never contains codes.
- **Light.** It doesn't poll; it only reacts to system events. When idle it uses 0 % CPU and
  about 9 MB of RAM.
- **One permission.** It only needs Accessibility, so it can read the card and type the digits.
- English and Czech UI. macOS 13 or later, Apple Silicon and Intel.

## Install

1. Download the latest **Code-Fill-for-iCloud-….zip** from
   [Releases](https://github.com/filippohl785/code-fill-for-icloud/releases/latest) and open it.
2. Move **Code Fill for iCloud.app** to your **Applications** folder.
3. Open Code Fill. macOS will say it can't verify the developer, because Code Fill is a free app
   without a paid Apple certificate. Click **Done**.
4. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to
   Code Fill, then confirm.
5. In the Code Fill window, click **Open Accessibility Settings** and turn on **Code Fill for iCloud**.

Code Fill now lives in the menu bar (cloud icon) and starts at login. You can turn that off in its
menu.

> **Updating:** quit Code Fill from the menu, replace the app, and open it again. macOS treats every
> build as a new app, so you need to grant Accessibility again: remove Code Fill with **−** and add
> it with **+**.

## Use

Click into a login field in Firefox. When the extension popup and the macOS card with the code
appear, Code Fill types the code into the popup within a fraction of a second. If it ever doesn't,
press **⌃⌥⌘C**.

The menu bar icon shows the status and the last result, and lets you pause auto-fill, toggle
start at login, and open the log.

## How it works

1. The card is shown by Apple's `PasswordManagerBrowserExtensionHelper`, which Firefox starts as
   the extension's native messaging host. Code Fill watches for that process (KVO on the running
   apps list) and subscribes to its window events (`AXObserver`).
2. When the card appears, Code Fill checks that Firefox is in front and that its front window is
   the small extension popup, not a web page.
3. It reads the card's texts through the Accessibility API, the same interface VoiceOver uses, and
   finds the 6-digit code.
4. It types the digits as numeric keypad keys, so it works with any keyboard layout. Before each
   digit it checks again that Firefox is still in front.

Safety rails:

- It never reads Firefox's own windows.
- A window only counts as the card if it is small (no more than 60 texts) and mentions Firefox.
- It never auto-types the same code twice.
- It never types unless Firefox is in front.

## Build from source

You need the Xcode Command Line Tools (`xcode-select --install`). No paid account is needed.

```
git clone https://github.com/filippohl785/code-fill-for-icloud.git
cd code-fill-for-icloud
./build.sh --install        # builds, copies to ~/Applications and launches
```

An app you build yourself isn't quarantined, so the “Open Anyway” step is not needed.

## Troubleshooting

- **The log** is in the menu under **Show Log**, or at `~/Library/Logs/CodeFill.log`. Lines like
  `auto: card visible but not filled — …` say why a code was skipped.
- **Accessibility is on but Code Fill says it's missing:** the entry belongs to an older build.
  Remove it with **−** and add Code Fill again.
- **Diagnostics** (Terminal needs the Accessibility permission for these):

  ```
  B="$HOME/Applications/Code Fill for iCloud.app/Contents/MacOS/CodeFill"
  "$B" --find    # finds the card: code + owning process
  "$B" --dump    # texts of every on-screen window, per process
  ```

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). The most useful
contribution is a report from a macOS language or setup where the card isn't recognized.

## Related

Using Chrome or another Chromium browser instead of Firefox? See
[CodeFiller](https://github.com/EthanPany/codefiller), a separate project that does the same for
Chromium browsers using screen capture and OCR.

## License

[MIT](LICENSE). Code Fill is an independent project, not affiliated with or endorsed by Apple or
Mozilla. iCloud and Firefox are trademarks of their respective owners.
