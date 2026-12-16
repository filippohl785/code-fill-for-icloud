// Menu bar icon with status and settings.

import AppKit
import ServiceManagement

final class StatusMenu: NSObject, NSMenuDelegate {
    private let controller: Controller
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()

    init(controller: Controller) {
        self.controller = controller
        super.init()
        menu.delegate = self
        item.menu = menu
        controller.onChange = { [weak self] in
            self?.updateIcon()
            Onboarding.shared.refresh()
        }
        updateIcon()
    }

    private func symbol(_ names: [String]) -> NSImage? {
        for n in names {
            if let img = NSImage(systemSymbolName: n, accessibilityDescription: "Code Fill for iCloud") {
                img.isTemplate = true
                return img
            }
        }
        return nil
    }

    private func updateIcon() {
        let warn = !controller.isTrusted
        item.button?.image = warn
            ? symbol(["exclamationmark.triangle.fill"])
            : menuBarIcon(unlocked: controller.isUnlocked && controller.autoFillEnabled)
        item.button?.appearsDisabled = !warn && !controller.autoFillEnabled
        item.button?.toolTip = "Code Fill for iCloud — \(statusText)"
    }

    private var statusText: String {
        if !controller.isTrusted { return L("Needs Accessibility permission", "Chybí oprávnění Zpřístupnění") }
        if !controller.autoFillEnabled { return L("Auto-fill paused", "Automatické vyplňování pozastaveno") }
        if controller.isUnlocked {
            let names = controller.unlockedBrowsers.joined(separator: ", ")
            return L("Unlocked in \(names) until it quits", "Odemčeno v: \(names), dokud neskončí")
        }
        if controller.isWatching { return L("Ready — watching the Passwords helper", "Připraveno — sleduji pomocníka Hesel") }
        return L("Ready — waiting for a browser", "Připraveno — čekám na prohlížeč")
    }

    // Rebuilt every time the menu opens, so it always shows the current state.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let title = NSMenuItem(title: "Code Fill for iCloud \(appVersion)", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(disabled((controller.isTrusted ? "● " : "⚠︎ ") + statusText))
        if let r = controller.lastResult {
            menu.addItem(disabled(L("Last: ", "Naposledy: ") + r))
        }
        if !controller.isTrusted {
            menu.addItem(action(L("Grant Accessibility Permission…", "Povolit Zpřístupnění…"), #selector(grant)))
        }
        let updater = Updater.shared
        if let r = updater.available {
            let up = action(updater.busy ? L("Updating…", "Aktualizuji…")
                                         : L("Update to Version \(r.version)…", "Aktualizovat na verzi \(r.version)…"),
                            #selector(installUpdate))
            up.isEnabled = !updater.busy
            menu.addItem(up)
        }

        menu.addItem(.separator())
        let auto = action(L("Fill In Code Automatically", "Vyplňovat kód automaticky"), #selector(toggleAuto))
        auto.state = controller.autoFillEnabled ? .on : .off
        menu.addItem(auto)
        menu.addItem(disabled(L("Manual fill: ⌃⌥⌘C", "Ruční vyplnění: ⌃⌥⌘C")))
        let login = action(L("Open at Login", "Spouštět po přihlášení"), #selector(toggleLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        let check = action(L("Check for Updates…", "Zkontrolovat aktualizace…"), #selector(checkUpdates))
        check.isEnabled = !updater.busy
        menu.addItem(check)
        let autoCheck = action(L("Check for Updates Automatically", "Kontrolovat aktualizace automaticky"),
                               #selector(toggleUpdateChecks))
        autoCheck.state = updater.automaticChecks ? .on : .off
        menu.addItem(autoCheck)

        menu.addItem(.separator())
        menu.addItem(action(L("How It Works…", "Jak to funguje…"), #selector(showHelp)))
        menu.addItem(action(L("Show Log", "Zobrazit log"), #selector(showLog)))
        menu.addItem(action(L("Project on GitHub", "Projekt na GitHubu"), #selector(openRepo)))
        menu.addItem(.separator())
        let quit = NSMenuItem(title: L("Quit Code Fill for iCloud", "Ukončit Code Fill for iCloud"),
                              action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    private func disabled(_ text: String) -> NSMenuItem {
        let i = NSMenuItem(title: text, action: nil, keyEquivalent: "")
        i.isEnabled = false
        return i
    }

    private func action(_ text: String, _ sel: Selector) -> NSMenuItem {
        let i = NSMenuItem(title: text, action: sel, keyEquivalent: "")
        i.target = self
        return i
    }

    @objc private func grant() { controller.requestAccessibility() }
    @objc private func toggleAuto() { controller.autoFillEnabled.toggle() }
    @objc private func showHelp() { Onboarding.shared.show() }
    @MainActor @objc private func checkUpdates() { Task { await Updater.shared.check(userInitiated: true) } }
    @MainActor @objc private func toggleUpdateChecks() { Updater.shared.automaticChecks.toggle() }
    @MainActor @objc private func installUpdate() {
        guard let r = Updater.shared.available else { return }
        Updater.shared.offer(r)
    }
    @objc private func openRepo() { NSWorkspace.shared.open(repoURL) }

    @objc private func showLog() {
        if !FileManager.default.fileExists(atPath: logURL.path) { log("log opened") }
        NSWorkspace.shared.open(logURL)
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
                log("login item removed")
            } else {
                try SMAppService.mainApp.register()
                log("login item registered")
                if SMAppService.mainApp.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                }
            }
        } catch {
            log("login item change failed: \(error.localizedDescription)")
            NSSound.beep()
        }
    }
}
