# Contributing to Code Fill for iCloud

Thanks for helping! Bug reports, ideas and pull requests are all welcome.

## Reporting a problem

Open an issue and include:

- your macOS version, its UI language and your Firefox version,
- the relevant lines from the log: menu bar icon → **Show Log**, or `~/Library/Logs/CodeFill.log`
  (it never contains codes),
- if the card isn't recognized: the output of `--dump` while the card is on screen (see below).
  **Replace the 6-digit code with `XXXXXX` before posting.**

## Development

You need macOS 13+ and the Xcode Command Line Tools. No Xcode project and no dependencies.

```
ARCHS=arm64 ./build.sh --install   # fast single-arch build, install, launch
```

Every new build has a new ad-hoc signature, so macOS asks for the Accessibility permission again.
Remove Code Fill from the list with **−** and add it again.

| File | What it does |
|------|--------------|
| `src/main.swift` | entry point and the diagnostic command-line modes |
| `src/Controller.swift` | hotkey, watching the card process, auto-fill, typing |
| `src/CardReader.swift` | reading the card through the Accessibility API, finding the code |
| `src/Keyboard.swift` | Firefox and popup checks, synthetic key presses |
| `src/StatusMenu.swift` | menu bar icon and menu |
| `src/Onboarding.swift` | welcome and permission window |
| `src/Support.swift` | settings, localization (`L("English", "Czech")`), log |
| `scripts/make-icon.swift` | regenerates `Resources/AppIcon.icns` |

### Diagnostics

```
B="$HOME/Applications/Code Fill for iCloud.app/Contents/MacOS/CodeFill"
"$B" --find     # find the card: code + owning process (Terminal needs Accessibility)
"$B" --dump     # texts of every on-screen window, per process
printf 'Enable Password AutoFill for Firefox\n482 917\n' | "$B" --match            # → 482917
printf 'Automatisches Ausfüllen für Firefox\n482 917\n' | "$B" --match --known-owner
```

### Principles

Please keep these in pull requests:

- **No polling, no timers that run while idle.** Only react to system events.
- **No network, no screenshots.** It reads nothing but the card.
- **Never log the code.**
- **Never type unless Firefox is in front.** Auto-fill types only into the small popup window.

### Adding a UI language

All UI strings use `L("English", "Czech")` in `src/Support.swift`. To add a language, extend
that helper, for example to a small lookup table keyed by language code. A pull request that
does this is welcome.

## Releasing (maintainers)

Bump nothing by hand. Tag and push, and GitHub Actions builds the app and publishes the release:

```
git tag v1.1.0 && git push origin v1.1.0
```
