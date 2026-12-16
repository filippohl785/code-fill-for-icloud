# Contributing to Code Fill for iCloud

Thanks for helping! Bug reports, ideas and pull requests are all welcome.

## Reporting a problem

Open an issue and include:

- your macOS version, its UI language, and your browser and its version,
- the relevant lines from the log: menu bar icon → **Show Log**, or `~/Library/Logs/CodeFill.log`
  (it never contains codes),
- if the card isn't recognized: the output of `--dump` while the card is on screen (see below).
  It hides codes automatically, but please double-check before posting.

## Development

You need macOS 13+ and the Xcode Command Line Tools. No Xcode project and no dependencies.

```
ARCHS=arm64 ./build.sh --install   # fast single-arch build, install, launch
scripts/test.sh                    # run the tests (CI runs them on every pull request)
```

Your builds are signed ad-hoc (only the maintainer has the project certificate), so macOS asks
for the Accessibility permission again after each build. The app removes its own stale entry, so
you just switch the new one on. `CodeFill --signature` prints the signature macOS uses.

| File | What it does |
|------|--------------|
| `src/main.swift` | entry point and the diagnostic command-line modes |
| `src/Controller.swift` | hotkey, watching the card process, auto-fill, typing |
| `src/CardReader.swift` | reading the card through the Accessibility API, finding the code |
| `src/Browsers.swift` | Supported browsers, and the checks of the Passwords helper and its browser |
| `src/Keyboard.swift` | Popup check, synthetic key presses |
| `src/StatusMenu.swift` | menu bar icon and menu |
| `src/Onboarding.swift` | welcome and permission window |
| `src/Security.swift` | Apple-signature check, code redaction, log sanitizing |
| `src/Artwork.swift` | menu bar icon |
| `src/Updater.swift` | update check, verified download and in-place install |
| `src/Support.swift` | settings, localization (`L("English", "Czech")`), log |
| `scripts/make-icon.swift` | regenerates `Resources/AppIcon.icns` and `docs/icon.png` |
| `scripts/test.sh` | tests for code matching, redaction, versions and signing |
| `scripts/make-dmg.sh` | builds the installer disk image (`dmg-settings.py`, pinned `dmg-requirements.txt`) |
| `scripts/make-dmg-background.swift` | regenerates `Resources/dmg-background.tiff` |

### Diagnostics

```
B="$HOME/Applications/Code Fill for iCloud.app/Contents/MacOS/CodeFill"   # your build; a download is in /Applications
"$B" --helpers  # Passwords helpers, their browsers and the checks (no permission needed)
"$B" --find     # find the card: code + browser (Terminal needs Accessibility)
"$B" --dump     # window texts of verified helpers, codes replaced with XXXXXX
printf 'Enable Password AutoFill for Firefox\n482 917\n' | "$B" --match            # → 482917
```

### Principles

Please keep these in pull requests:

- **No polling, no timers that run while idle.** Only react to system events.
- **No screenshots, no clipboard, no new network access.** It reads nothing but the card. The
  only connection is the update check in `src/Updater.swift`; keep it that way.
- **Read only verified Passwords helpers** (`checkHelper` in `src/Browsers.swift`). Never query a
  browser through Accessibility. Never add a browser extension or anything that sees passwords.
- **Never log the code.**
- **Type only into the browser that started the helper**, only while it is in front. Auto-fill
  types only into the small popup window.

### Adding a UI language

All UI strings use `L("English", "Czech")` in `src/Support.swift`. To add a language, extend
that helper, for example to a small lookup table keyed by language code. A pull request that
does this is welcome.

## Releasing (maintainers)

Bump nothing by hand. Tag and push, and GitHub Actions builds the app and publishes the release:

```
git tag v1.1.0 && git push origin v1.1.0
```

The release workflow signs with the project certificate from the `SIGNING_P12_BASE64` and
`SIGNING_P12_PASSWORD` repository secrets and fails if the result isn't signed with it
(`REQUIRE_SIGNING=1`). The private key is kept only in those secrets and
in an offline backup, so releases are signed only by the workflow. (If a dedicated keychain exists in
`~/.config/code-fill-for-icloud/signing`, `build.sh` signs with it; normally it doesn't.)
