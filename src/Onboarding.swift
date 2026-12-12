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
            ? L("✅ Permission granted. CodeFill is ready — you can close this window.",
                "✅ Oprávnění uděleno. CodeFill je připravený — okno můžeš zavřít.")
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
        w.title = "CodeFill"
        w.isReleasedWhenClosed = false
        w.delegate = self

        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 64).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 64).isActive = true

        let title = NSTextField(labelWithString: L("CodeFill fills in the iCloud Passwords code in Firefox",
                                                    "CodeFill vyplní kód Hesel na iCloudu ve Firefoxu"))
        title.font = .boldSystemFont(ofSize: 15)
        title.lineBreakMode = .byWordWrapping
        title.maximumNumberOfLines = 0

        let header = NSStackView(views: [icon, title])
        header.alignment = .centerY
        header.spacing = 14

        var body = L("""
            When the iCloud Passwords extension asks for a 6-digit verification code, \
            CodeFill reads it from the macOS card and types it into the extension popup for you.

            It needs one permission, Accessibility, to read the card and type the digits:
              1. Click “Open Accessibility Settings”.
              2. Turn on CodeFill in the list.
                  Already listed (e.g. after an update)? Remove it with − and add it again with +.

            After that it works on its own. Manual fallback: ⌃⌥⌘C.
            CodeFill lives in the menu bar (cloud icon). Everything stays on your Mac — no network, \
            no screenshots, and it reads nothing but the card.
            """, """
            Když rozšíření Hesla na iCloudu chce 6místný ověřovací kód, CodeFill ho přečte \
            z kartičky macOS a napíše za tebe do popupu rozšíření.

            Potřebuje jedno oprávnění, Zpřístupnění, aby mohl kartičku přečíst a napsat číslice:
              1. Klikni na „Otevřít nastavení Zpřístupnění“.
              2. V seznamu zapni CodeFill.
                  Už tam je (např. po aktualizaci)? Odeber ho tlačítkem − a přidej znovu přes +.

            Pak už funguje sám. Ruční záloha: ⌃⌥⌘C.
            CodeFill najdeš v menu baru (ikona mraku). Všechno zůstává na tvém Macu — žádná síť, \
            žádné screenshoty a nečte nic jiného než kartičku.
            """)
        if Controller.shared.isTranslocated {
            body = L("⚠️ Move CodeFill to the Applications folder first, then open it again.\n\n",
                     "⚠️ Nejdřív přesuň CodeFill do složky Aplikace a pak ho otevři znovu.\n\n") + body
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
