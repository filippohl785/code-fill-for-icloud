# Security

Code Fill for iCloud holds the macOS **Accessibility** permission, which lets an app read other
apps' windows and send key presses. That is powerful, so the app is built to use as little of it
as possible. This page explains exactly what it does, what protects you, and how to report a
problem.

## Reporting a vulnerability

Please **don't open a public issue** for security problems. Use GitHub's private reporting
instead: **Security → Report a vulnerability** on this repository. You will get a reply as soon
as possible, and a fix will be released before any details are made public.

Only the latest release is supported with security fixes.

## What the app does, and nothing more

| | |
|---|---|
| **Reads** | Only windows of **Apple's genuine Passwords helper** (see *Where a code may come from and go* below). Every other app, including the browsers, is skipped without being looked at. |
| **Uses** | One 6-digit number from the “Enable Password AutoFill” card. |
| **Types** | At most six digits, as numeric-keypad keys, only into the browser that started that helper, and only while that browser is the front app. With automatic fill, only into its small popup window. |
| **Stores** | A few settings: auto-fill on/off, update checks on/off, a first-run flag and its own code signature (to notice when the permission entry no longer applies). Plus a log of events that **never contains codes**. Nothing else is written. |
| **Runs** | Only `/usr/bin/tccutil reset Accessibility io.github.filippohl785.CodeFillForICloud`, once, when its own signature changed (see below). It never touches other apps' permissions. |
| **Network** | Only the update check: once a day (and when you choose *Check for Updates…*) it requests `api.github.com/repos/filippohl785/code-fill-for-icloud/releases/latest`, without an account, cookies or any data about you. It downloads a release only when you click **Update**, and only from this repository's release page. Turn off *Check for Updates Automatically* and it never connects anywhere. |
| **Screen** | No screenshots, no screen recording, no OCR. It does not need or ask for Screen Recording. |
| **Clipboard** | Never read or written. |

## Where a code may come from and go

Each browser starts its own copy of Apple's Passwords helper (the native messaging host of the
iCloud Passwords extension), and that copy shows the card. Before Code Fill reads or watches a
process, and again right before it types, all of these must hold:

1. The running process satisfies the code requirement
   `identifier "com.apple.PasswordManagerBrowserExtensionHelper" and anchor apple`: it is that exact
   helper, signed by Apple itself.
2. Its executable runs from the system volume (`/System/…`, from the kernel's `proc_pidpath`).
3. Its parent process, from the kernel's process table, is a supported browser…
4. …whose signature is valid and was issued to that browser's vendor:
   `identifier "<bundle ID>" and anchor apple generic and certificate leaf[subject.OU] = "<Team ID>"`.

| Browser | Team ID |
|---|---|
| Firefox, Developer Edition, Nightly (Mozilla) | `43AQ936H96` |
| Google Chrome, Beta, Dev, Canary | `EQHXZ8M8AV` |
| Microsoft Edge | `UBF8T346G9` |
| Brave | `KL8N8XSYF4` |
| Vivaldi | `4XF3XNRN6Y` |
| Arc | `S6N382Y83G` |

The code from a helper is typed only into the browser that started it, and only while that very
browser process is in front. A wrong Team ID can only make a browser unsupported, never trusted.
Run `CodeFill --helpers` to see the result of these checks on your Mac.

## Protections

- **Fake cards are rejected.** A malicious app could copy the Passwords helper's name or bundle ID,
  but it cannot carry Apple's signature, run from the sealed system volume, or claim a browser
  vendor's signature. A fake “browser” that starts the real helper itself fails check 4, so it
  never receives a code.
- **Only digits, only into the right browser.** Even if it were fooled, the app can only ever type
  six digits (0–9) and never any other keys, commands or text. Before every digit it checks again
  that the browser which asked for the code is in front.
- **No code injection.** The app is signed with the **hardened runtime**. macOS refuses to load
  foreign libraries into it (for example via `DYLD_INSERT_LIBRARIES`) or to attach debuggers, so
  other software can't borrow its Accessibility permission.
- **Strict card matching.** Within the verified helper, a window only counts as the card if it is
  small (no more than 60 texts) and contains exactly one 6-digit code.
- **Browsers stay untouched.** The app never queries a browser through Accessibility (which would
  also switch on its accessibility engine). The popup check uses only the system window list
  (owner, size).
- **Your passwords stay with Apple.** You keep Apple's official extension; Code Fill doesn't
  replace it, doesn't talk to it and never sees a password.
- **Safe diagnostics.** `--dump` lists only verified helpers and replaces anything that looks
  like a code with `XXXXXX`. Log lines are stripped of control characters, so other apps' names
  can't forge log entries.
- **No idle activity.** No polling or background timers. The app only reacts to system events
  (hotkey, window events of the Passwords helper, app launches and exits).

## How updates are protected

An update is installed only after the user clicks **Update**, and only if all of these hold:

- it comes from this repository's GitHub release (HTTPS, `github.com/filippohl785/code-fill-for-icloud/releases/download/…`);
- its SHA-256 matches the release's `SHA256SUMS.txt`;
- it is this app (same bundle ID) with the advertised version number;
- its code signature is valid and made with **the project certificate**, checked against the
  certificate's fingerprint built into the app. A file planted in the release, or a hijacked
  download, can't pass this without the private key.

The new version replaces the old one in place. Downloads made by the app itself aren't quarantined,
so there is no **Open Anyway** step, and because the signature is the same, the Accessibility
permission carries over. If the app's folder isn't writable, the release page opens instead.

## Verifying a download

Every release is built by GitHub Actions from this repository's source, with actions pinned to
exact commits. The release includes a SHA-256 checksum and a signed **build provenance
attestation**.

```
shasum -a 256 -c SHA256SUMS.txt
gh attestation verify Code-Fill-for-iCloud-v1.1.0.dmg --repo filippohl785/code-fill-for-icloud
```

The first command checks that the files weren't corrupted or swapped. The second (needs the
[GitHub CLI](https://cli.github.com)) proves that the disk image was built by this repository's release
workflow, not uploaded by hand.

You can also build the app yourself from source. See the README.

## Why macOS warns about the app

Releases are signed with the project's own certificate rather than a paid Apple Developer ID, so
they aren't notarized, and macOS asks you to confirm the app once after downloading it
(**Open Anyway**). Updates installed by the app itself don't need this. That is expected for free
open-source apps and doesn't affect the protections above. If you prefer, build it from source: an app you build
yourself isn't quarantined.

## How the Accessibility permission carries over

macOS remembers the permission by the app's code signature. Every release is signed with the same
project certificate (SHA-1 `18da1194c3afd86efb3e2372a065ce4a41831740`), so an update keeps the
permission, and an app signed by anyone else never inherits it.

- **The signing key** is kept only by the maintainer and in encrypted GitHub secrets, which are
  used only by the release workflow on a version tag and never exposed to pull requests. During
  the build it sits in a temporary keychain that is deleted afterwards. The release workflow
  refuses to publish anything not signed with this exact certificate.
- **Builds from source** are signed ad-hoc, so macOS asks for the permission again after each
  build. A copy someone else rebuilt or modified can never use your permission.
- **If the signature changes**, the app removes its own now-invalid permission entry (with
  `tccutil reset Accessibility io.github.filippohl785.CodeFillForICloud`) and asks again. It only
  ever touches its own entry.
- **If the key were ever compromised**, a new certificate would be issued and announced in the
  release notes, and you would grant the permission once more.

## Removing the app completely

1. Menu bar icon → **Quit Code Fill for iCloud**.
2. Delete **Code Fill for iCloud.app**.
3. System Settings → Privacy & Security → **Accessibility**: remove the entry (−).
4. System Settings → General → **Login Items**: remove the entry, if it is still listed.
5. Optionally delete the log `~/Library/Logs/CodeFill.log` and the settings:
   `defaults delete io.github.filippohl785.CodeFillForICloud`.
