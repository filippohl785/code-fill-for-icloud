// Welcome window: explains the app and walks through the one permission.
// Shown on launch while the permission is missing, and from the menu.

import AppKit

final class Onboarding: NSObject, NSWindowDelegate {
    static let shared = Onboarding()

    private var window: NSWindow?
    private let statusLabel = NSTextField(labelWithString: "")
    private let grantButton = NSButton()
    private var closeWhenGranted = false

    func show() {
        if window == nil { build() }
        closeWhenGranted = !Controller.shared.isTrusted
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.center()
        window?.makeKeyAndOrderFront(nil)
    }

    /// Updates the permission status; closes the window shortly after the
    /// permission is granted if it was opened to ask for it.
    func refresh() {
        guard let window, window.isVisible else { return }
        let trusted = Controller.shared.isTrusted
        statusLabel.stringValue = trusted
            ? L("✅ Permission granted. Code Fill is ready — you can close this window.",
                "✅ Oprávnění uděleno. Code Fill je připravený — okno můžeš zavřít.")
            : L("⏳ Waiting for the Accessibility permission…",
                "⏳ Čekám na oprávnění Zpřístupnění…")
        grantButton.isHidden = trusted
        if trusted && closeWhenGranted {
            closeWhenGranted = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in self?.window?.close() }
        }
    }

    private func build() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 500, height: 100),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Code Fill for iCloud"
        w.isReleasedWhenClosed = false
        w.delegate = self

        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 64).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 64).isActive = true

        let title = NSTextField(labelWithString: "Code Fill for iCloud")
        title.font = .boldSystemFont(ofSize: 18)
        title.lineBreakMode = .byWordWrapping
        title.maximumNumberOfLines = 0

        let header = NSStackView(views: [icon, title])
        header.alignment = .centerY
        header.spacing = 14

        var body = L("""
            When the iCloud Passwords extension asks for a 6-digit verification code, \
            Code Fill reads it from the macOS card and types it into the extension popup for you.

            It needs one permission, Accessibility, to read the card and type the digits:
              1. Click “Open Accessibility Settings”.
              2. Turn on Code Fill for iCloud in the list.
                  Switched on but it still says it's missing? Remove it with −, then click the button again.

            After that it works on its own. Manual fallback: ⌃⌥⌘C.
            Code Fill lives in the menu bar (cloud icon). It reads nothing but the card, takes no screenshots \
            and only contacts GitHub once a day to check for updates.
            """, """
            Když rozšíření Hesla na iCloudu chce 6místný ověřovací kód, Code Fill ho přečte \
            z kartičky macOS a napíše za tebe do popupu rozšíření.

            Potřebuje jedno oprávnění, Zpřístupnění, aby mohl kartičku přečíst a napsat číslice:
              1. Klikni na „Otevřít nastavení Zpřístupnění“.
              2. V seznamu zapni Code Fill for iCloud.
                  Je zapnutý, a přesto hlásí, že chybí? Odeber ho tlačítkem − a klikni na tlačítko znovu.

            Pak už funguje sám. Ruční záloha: ⌃⌥⌘C.
            Code Fill najdeš v menu baru (ikona mraku). Nečte nic jiného než kartičku, nedělá screenshoty \
            a jednou denně se jen zeptá GitHubu na aktualizace.
            """)
        if Controller.shared.isTranslocated {
            body = L("⚠️ Move Code Fill for iCloud to the Applications folder first, then open it again.\n\n",
                     "⚠️ Nejdřív přesuň Code Fill for iCloud do složky Aplikace a pak ho otevři znovu.\n\n") + body
        }
        let text = NSTextField(wrappingLabelWithString: body)
        text.preferredMaxLayoutWidth = 452

        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)

        grantButton.title = L("Open Accessibility Settings", "Otevřít nastavení Zpřístupnění")
        grantButton.bezelStyle = .rounded
        grantButton.keyEquivalent = "\r"
        grantButton.target = self
        grantButton.action = #selector(grant)

        let close = NSButton(title: L("Close", "Zavřít"), target: self, action: #selector(closeWindow))
        close.bezelStyle = .rounded

        let spacer = NSView()
        let buttons = NSStackView(views: [spacer, close, grantButton])
        buttons.spacing = 10

        let stack = NSStackView(views: [header, text, statusLabel, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 16
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)
        stack.translatesAutoresizingMaskIntoConstraints = false
        buttons.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            stack.widthAnchor.constraint(equalToConstant: 500),
            buttons.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -48),
        ])
        w.contentView = content
        window = w
    }

    @objc private func grant() { Controller.shared.requestAccessibility() }
    @objc private func closeWindow() { window?.close() }
}
