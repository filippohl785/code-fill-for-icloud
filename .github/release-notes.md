## What's new

- **Google Chrome** is supported, next to Firefox. Microsoft Edge, Brave, Vivaldi and Arc use the
  same Apple extension and should work too (not tested yet — please report how it goes).
- **Stricter origin checks.** The code is read only from Apple's genuine Passwords helper running
  from the system volume, and typed only into the browser that started it, after checking that
  browser is signed by its vendor. `CodeFill --helpers` shows the checks on your Mac.
- The check mark in the menu bar now says which browser is unlocked.
- **Fixed:** when you opened iCloud Passwords from the toolbar button, the first digit could get
  lost. Code Fill now pauses for a moment before the first digit, and if the card still asks for
  the code, it clears the boxes and types it once more.

## Install

1. Download **Code-Fill-for-iCloud-….dmg** below and open it.
2. Drag **Code Fill for iCloud** onto the **Applications** folder in the window that appears.
3. Open Code Fill from Applications. macOS will say it can't verify the developer, because Code
   Fill is a free app without a paid Apple certificate. Click **Done**.
4. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to
   Code Fill, then confirm. You only need to do this once.
5. In the Code Fill window, click **Open Accessibility Settings** and turn on Code Fill.

That's it. The code fills in automatically; ⌃⌥⌘C is the manual fallback.

**Updating:** Code Fill offers new versions itself and installs them in one click, keeping the
Accessibility permission. (Coming from 1.0.0, which has no updater yet: quit it and install this
version from the disk image, replacing the old app.)

**Verify the download** (optional): `shasum -a 256 -c SHA256SUMS.txt`, and
`gh attestation verify Code-Fill-for-iCloud-<version>.dmg --repo filippohl785/code-fill-for-icloud`
proves it was built by this repository's release workflow. See SECURITY.md.

The `.zip` contains the same app and is used by the built-in updater.

---

**Instalace česky:** stáhni DMG, otevři ho a přetáhni Code Fill for iCloud na složku Aplikace. Pak ho
otevři ze složky Aplikace. Když ho macOS zablokuje, klikni na „Hotovo“, pak v Nastavení systému →
Soukromí a zabezpečení klikni na „Přesto otevřít“. Nakonec v okně Code Fill povol Zpřístupnění.
Nové verze aplikace nabídne sama a nainstaluje jedním klikem, oprávnění zůstane zachované.

**Novinky:** kromě Firefoxu funguje i **Google Chrome** (Edge, Brave, Vivaldi a Arc by měly taky).
Kód se čte jen z pravého pomocníka Hesel od Applu a píše se jen do prohlížeče, který ho spustil,
po ověření podpisu jeho výrobce. Opraveno: při otevření Hesel z ikony na liště se už neztrácí
první číslice.
