## What's new

- The cloud icon in the menu bar gets a **check mark** once the code is accepted: iCloud Passwords
  is unlocked in Firefox until you quit Firefox. The menu says *Unlocked in this Firefox session*.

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

**Novinka:** po přijetí kódu dostane ikona mraku v menu baru fajfku. Hesla na iCloudu jsou ve
Firefoxu odemčená, dokud ho neukončíš.
