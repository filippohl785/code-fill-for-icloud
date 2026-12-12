## Install

1. Download **Code-Fill-for-iCloud-….zip** below and open it.
2. Move **Code Fill for iCloud.app** to your **Applications** folder.
3. Open Code Fill. macOS will say it can't verify the developer, because Code Fill is a free app
   without a paid Apple certificate. Click **Done**.
4. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to
   Code Fill, then confirm. You only need to do this once per version.
5. In the Code Fill window, click **Open Accessibility Settings** and turn on Code Fill.

That's it. The code fills in automatically; ⌃⌥⌘C is the manual fallback.

**Verify the download** (optional): `shasum -a 256 -c SHA256SUMS.txt`, and
`gh attestation verify Code-Fill-for-iCloud-<version>.zip --repo filippohl785/code-fill-for-icloud`
proves it was built by this repository's release workflow. See SECURITY.md.

**Updating:** quit Code Fill from its menu bar icon, replace the app and open it again. The
Accessibility permission is kept (releases since 1.0.0 are signed with the same certificate).

---

**Instalace česky:** stáhni ZIP, přesuň Code Fill for iCloud.app do Aplikací a otevři ho. Když ho macOS
zablokuje, klikni na „Hotovo“, pak v Nastavení systému → Soukromí a zabezpečení klikni na
„Přesto otevřít“. Nakonec v okně Code Fill povol Zpřístupnění.
Při aktualizaci jen nahraď aplikaci, oprávnění zůstane zachované.
