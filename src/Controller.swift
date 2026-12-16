// App logic: hotkey, watching the card process, auto-fill and typing.
//
// Everything is event-driven, nothing polls:
//   • ⌃⌥⌘C (Carbon hotkey, needs no permission)
//   • AXObserver events from the card process (new window/element/value)
//   • KVO on NSWorkspace.runningApplications (card process started/stopped;
//     each browser spawns its own, so didLaunchApplication is never posted)
//   • kqueue process-exit source for each watched process
//   • browser activation, Accessibility permission changes

import AppKit
import ApplicationServices
import Carbon.HIToolbox
import ServiceManagement

final class Controller: NSObject, NSApplicationDelegate {
    static let shared = Controller()

    /// Called whenever something the UI shows has changed.
    var onChange: (() -> Void)?

    private(set) var lastResult: String?

    /// One verified Passwords helper, watched for its card.
    private struct Watch {
        let observer: AXObserver
        let exit: DispatchSourceProcess
        let retry: DispatchWorkItem?
        let browserPid: pid_t
        let browserName: String
    }
    private var watches: [pid_t: Watch] = [:]
    /// Processes that claimed to be the helper but failed a check (logged once).
    private var rejected: Set<pid_t> = []
    /// The last code typed for each helper (not typed twice).
    private var typedCodes: [pid_t: String] = [:]
    var isWatching: Bool { !watches.isEmpty }

    private var hotKeyRef: EventHotKeyRef?
    private var flagsMonitor: Any?
    private var flagsTimeout: DispatchWorkItem?
    private var autoWork: [DispatchWorkItem] = []
    private var typing = false
    private var burstStart: Date?
    private var quickAttempt: DispatchWorkItem?
    private var lastSkipReason = ""
    /// Browsers (pid → name) in which a typed code was accepted (Apple's card
    /// closed right after). Cleared when that browser quits or asks again.
    private var unlocked: [pid_t: String] = [:]
    private var unlockChecks: [DispatchWorkItem] = []
    private var retryCheck: DispatchWorkItem?
    /// Names of the running browsers that are unlocked, e.g. ["Firefox"].
    var unlockedBrowsers: [String] { unlocked.filter { isAlive($0.key) }.map(\.value).sorted() }
    var isUnlocked: Bool { !unlockedBrowsers.isEmpty }
    private var runningAppsObservation: NSKeyValueObservation?
    private var statusMenu: StatusMenu?

    var isTrusted: Bool { AXIsProcessTrusted() }

    var autoFillEnabled: Bool {
        get { !UserDefaults.standard.bool(forKey: DefaultsKey.autoFillDisabled) }
        set {
            UserDefaults.standard.set(!newValue, forKey: DefaultsKey.autoFillDisabled)
            if !newValue { endBurst() }
            log("auto-fill \(newValue ? "enabled" : "paused")")
            onChange?()
        }
    }

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        trimLogIfLarge()
        log("start, version \(appVersion)")
        let hadPreviousRun = UserDefaults.standard.bool(forKey: DefaultsKey.didFirstRun)
        registerHotKey()
        firstRunSetup()

        runningAppsObservation = NSWorkspace.shared.observe(\.runningApplications) { _, _ in
            DispatchQueue.main.async { Controller.shared.runningAppsChanged() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appActivated(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appTerminated(_:)),
            name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        // Posted by the system when the Accessibility list changes.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(accessibilityChanged),
            name: NSNotification.Name("com.apple.accessibility.api"), object: nil)

        statusMenu = StatusMenu(controller: self)
        Updater.shared.schedule()

        if isTrusted {
            rememberTrustedSignature()
            attachToHelpers()
        } else {
            log("waiting for the Accessibility permission")
            removeStaleAccessibilityEntry(hadPreviousRun: hadPreviousRun)
            Onboarding.shared.show()
        }
    }

    // MARK: - Keeping the permission entry usable

    func rememberTrustedSignature() {
        guard let sig = ownSignature() else { return }
        UserDefaults.standard.set(sig, forKey: DefaultsKey.trustedSignature)
    }

    /// macOS remembers the Accessibility permission by code signature. When the
    /// signature changed (a build signed differently, e.g. from source), the old
    /// entry still looks switched on but no longer applies, and switching it off
    /// and on doesn't help. Remove that entry once, so the system adds a fresh
    /// one that only needs to be switched on. Releases signed with the project
    /// certificate keep their signature, so this doesn't happen on updates.
    private func removeStaleAccessibilityEntry(hadPreviousRun: Bool) {
        let d = UserDefaults.standard
        guard let sig = ownSignature(), !isTranslocated else { return }
        let trusted = d.string(forKey: DefaultsKey.trustedSignature)
        guard trusted != sig, d.string(forKey: DefaultsKey.resetForSignature) != sig,
              trusted != nil || hadPreviousRun else { return }
        d.set(sig, forKey: DefaultsKey.resetForSignature)
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        p.arguments = ["reset", "Accessibility", bundleID]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run(); p.waitUntilExit() } catch { log("could not reset the old permission entry"); return }
        log("signature changed: removed the old Accessibility entry (status \(p.terminationStatus))")
        // Let the system list the app again, ready to be switched on.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(opts)
        }
    }

    /// Opening the app again while it runs shows the welcome/help window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        Onboarding.shared.show()
        return false
    }

    var isTranslocated: Bool { Bundle.main.bundlePath.contains("/AppTranslocation/") }

    private func firstRunSetup() {
        let d = UserDefaults.standard
        guard !d.bool(forKey: DefaultsKey.didFirstRun), !isTranslocated else { return }
        d.set(true, forKey: DefaultsKey.didFirstRun)
        // Start at login by default; can be turned off in the menu.
        do { try SMAppService.mainApp.register(); log("login item registered") }
        catch { log("login item registration failed: \(error.localizedDescription)") }
    }

    @objc private func accessibilityChanged() {
        // The change reaches AXIsProcessTrusted with a short delay.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self else { return }
            if self.isTrusted, self.watches.isEmpty {
                log("Accessibility permission granted")
                self.rememberTrustedSignature()
                self.attachToHelpers()
            }
            self.onChange?()
        }
    }

    func requestAccessibility() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    // MARK: - Hotkey ⌃⌥⌘C

    private func registerHotKey() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyReleased))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            Controller.shared.hotKeyReleased()
            return noErr
        }, 1, &spec, nil, nil)
        let id = EventHotKeyID(signature: OSType(0x4346_4C4C), id: 1) // 'CFLL'
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_C), UInt32(controlKey | optionKey | cmdKey), id,
                                         GetApplicationEventTarget(), 0, &hotKeyRef)
        log(status == noErr ? "hotkey ⌃⌥⌘C registered" : "cannot register hotkey ⌃⌥⌘C (\(status))")
    }

    fileprivate func hotKeyReleased() {
        guard !typing, flagsMonitor == nil else { return }
        // Synthetic digits must not combine with held ⌃/⌥/⌘: wait for release
        // (one-shot monitor, max 2 s — no polling).
        if CGEventSource.flagsState(.combinedSessionState).intersection(modifierMask).isEmpty {
            runFromHotkey()
            return
        }
        flagsMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] ev in
            guard let self else { return }
            if ev.modifierFlags.intersection(.deviceIndependentFlagsMask)
                .intersection([.control, .option, .command, .shift, .function]).isEmpty {
                self.stopWaitingForModifiers()
                self.runFromHotkey()
            }
        }
        let timeout = DispatchWorkItem { [weak self] in
            self?.stopWaitingForModifiers()
            log("hotkey: modifiers held for over 2 s — cancelled")
            NSSound.beep()
        }
        flagsTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: timeout)
    }

    private func stopWaitingForModifiers() {
        if let m = flagsMonitor { NSEvent.removeMonitor(m); flagsMonitor = nil }
        flagsTimeout?.cancel(); flagsTimeout = nil
    }

    private func runFromHotkey() {
        guard isTrusted else {
            log("hotkey: missing Accessibility permission")
            NSSound.beep()
            Onboarding.shared.show()
            return
        }
        guard let browser = frontBrowser() else {
            log("hotkey: no supported browser in front — not typing")
            setResult(L("No supported browser in front", "Vepředu není podporovaný prohlížeč"))
            NSSound.beep()
            return
        }
        let helpers = verifiedHelpers().filter { $0.browser.processIdentifier == browser.processIdentifier }
        guard let card = findCard(in: helpers.map(\.pid)), let helper = helpers.first(where: { $0.pid == card.pid }) else {
            log("hotkey: card with code not found")
            setResult(L("Card with code not found", "Kartička s kódem nenalezena"))
            NSSound.beep()
            return
        }
        if watches[helper.pid] == nil { attach(helper) }
        type(card.code, helper: helper, source: "hotkey")
    }

    // MARK: - Watching the Passwords helpers (one per browser)

    /// Starts watching every verified helper not watched yet, and logs once
    /// why a process that claims to be the helper is not trusted.
    private func attachToHelpers() {
        pruneVerdicts()
        for pid in helperCandidates() where watches[pid] == nil {
            let result = checkHelper(pid)
            if let helper = result.helper {
                attach(helper)
            } else if !rejected.contains(pid) {
                rejected.insert(pid)
                log("not watching pid \(pid): \(result.verdict.reason)")
            }
        }
    }

    /// The list of running apps changed: drop helpers that ended, watch new ones.
    fileprivate func runningAppsChanged() {
        guard isTrusted else { return }
        for pid in watches.keys where !isAlive(pid) {
            log("card process ended (pid \(pid))")
            detach(pid)
        }
        rejected = rejected.filter(isAlive)
        attachToHelpers()
    }

    @objc private func appActivated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              browserFamily(bundleID: app.bundleIdentifier) != nil else { return }
        runningAppsChanged()
        // The popup may only now have focus — try right away.
        if watches.values.contains(where: { $0.browserPid == app.processIdentifier }) { scheduleAutoAttempts() }
    }

    @objc private func appTerminated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              unlocked[app.processIdentifier] != nil else { return }
        setUnlocked(app.processIdentifier, nil)
    }

    private func attach(_ helper: PasswordsHelper, attempt: Int = 0) {
        let pid = helper.pid
        detach(pid, quietly: true)
        var obs: AXObserver?
        let err = AXObserverCreate(pid, { _, _, _, _ in
            Controller.shared.scheduleAutoAttempts()
        }, &obs)
        guard err == .success, let obs else {
            log("AXObserver for pid \(pid) failed (\(err.rawValue))")
            return
        }
        // Registered on the application element, these fire for all its
        // elements: new window, new element, value change (code text set).
        let appEl = AXUIElementCreateApplication(pid)
        let notifications = [kAXWindowCreatedNotification, kAXFocusedWindowChangedNotification,
                             kAXMainWindowChangedNotification, kAXApplicationShownNotification,
                             kAXCreatedNotification, kAXValueChangedNotification]
        var registered = 0
        for n in notifications {
            if AXObserverAddNotification(obs, appEl, n as CFString, nil) == .success { registered += 1 }
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)

        // A freshly started process may not answer yet — retry a few times
        // with growing pauses, then give up (the hotkey still works).
        var retry: DispatchWorkItem?
        if registered == 0 && attempt < 5 {
            let item = DispatchWorkItem { [weak self] in
                guard let self, self.watches[pid] != nil, isAlive(pid) else { return }
                self.attach(helper, attempt: attempt + 1)
            }
            retry = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 * pow(2, Double(attempt)), execute: item)
        }

        // The kernel (kqueue) reports the process exit reliably.
        let src = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        src.setEventHandler { [weak self] in
            guard let self, self.watches[pid] != nil else { return }
            log("card process ended (pid \(pid))")
            self.detach(pid)
        }
        src.resume()

        watches[pid] = Watch(observer: obs, exit: src, retry: retry,
                             browserPid: helper.browser.processIdentifier, browserName: helper.browserName)
        log("watching card process for \(helper.browserName) (pid \(pid), events \(registered)/\(notifications.count)\(attempt > 0 ? ", attempt \(attempt + 1)" : ""))")
        onChange?()
        // The window may have appeared before we attached.
        scheduleAutoAttempts()
    }

    private func detach(_ pid: pid_t, quietly: Bool = false) {
        guard let w = watches.removeValue(forKey: pid) else { return }
        CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(w.observer), .defaultMode)
        w.exit.cancel()
        w.retry?.cancel()
        typedCodes[pid] = nil
        if watches.isEmpty { endBurst() }
        if !quietly { onChange?() }
    }

    // MARK: - Auto-fill

    fileprivate func scheduleAutoAttempts() {
        guard autoFillEnabled else { return }
        if burstStart == nil {
            burstStart = Date()
            lastSkipReason = ""
            autoWork = autoAttemptDelays.map { delay in
                let item = DispatchWorkItem { [weak self] in self?.autoAttempt() }
                DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
                return item
            }
            let end = DispatchWorkItem { [weak self] in
                guard let self else { return }
                // Log a reason only if a card with a new code really is on screen.
                if !self.lastSkipReason.isEmpty, let card = findCard(in: Array(self.watches.keys)),
                   card.code != self.typedCodes[card.pid] {
                    log("auto: card visible but not filled — \(self.lastSkipReason)")
                }
                self.endBurst()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + (autoAttemptDelays.last ?? 0) + 0.1, execute: end)
            autoWork.append(end)
        }
        // A quick attempt after every event; bursts are coalesced into one.
        if quickAttempt == nil {
            let q = DispatchWorkItem { [weak self] in
                self?.quickAttempt = nil
                self?.autoAttempt()
            }
            quickAttempt = q
            DispatchQueue.main.asyncAfter(deadline: .now() + quickAttemptDelay, execute: q)
        }
    }

    private func endBurst() {
        autoWork.forEach { $0.cancel() }
        autoWork = []
        quickAttempt?.cancel()
        quickAttempt = nil
        burstStart = nil
    }

    private func autoAttempt() {
        guard autoFillEnabled, burstStart != nil, !typing, !watches.isEmpty, isTrusted else { return }
        // Cheap checks (no Accessibility calls) first, walking the card after.
        guard let browser = frontBrowser() else { lastSkipReason = "no supported browser in front"; return }
        let popup = popupInFront(browser)
        guard popup.ok else { lastSkipReason = "browser front window \(popup.size) is not the popup"; return }
        // Only the helper this browser started may supply its code.
        let pids = watches.filter { $0.value.browserPid == browser.processIdentifier }.map(\.key)
        guard !pids.isEmpty else { lastSkipReason = "no Passwords helper for the browser in front"; return }
        guard let card = findCard(in: pids) else { lastSkipReason = ""; return }
        let elapsed = Date().timeIntervalSince(burstStart ?? Date())
        endBurst()
        if card.code == typedCodes[card.pid] { return } // already typed this one
        // Re-check the helper right before trusting its code.
        guard let helper = checkHelper(card.pid).helper,
              helper.browser.processIdentifier == browser.processIdentifier else {
            log("auto: the helper no longer passes the checks — not typing")
            detach(card.pid)
            return
        }
        log(String(format: "auto: card found %.2f s after the event (%@, popup %@)", elapsed, helper.browserName, popup.size))
        type(card.code, helper: helper, source: "auto")
    }

    // MARK: - Result shown in the menu

    private func setResult(_ text: String) {
        let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short)
        lastResult = "\(text) (\(time))"
        onChange?()
    }

    // MARK: - Unlocked state

    /// Marks a browser unlocked (with its name) or locked (nil).
    private func setUnlocked(_ browserPid: pid_t, _ name: String?) {
        guard unlocked[browserPid] != name else { return }
        unlocked[browserPid] = name
        log(name != nil ? "unlocked: \(name!) — the card closed after the code was typed"
                        : "a browser is no longer unlocked (pid \(browserPid))")
        onChange?()
    }

    /// After typing, Apple's card closes once the extension accepted the code.
    /// Look for that a few times; if the card stays, the code was not taken.
    private func watchForUnlock(_ helper: PasswordsHelper) {
        let browserPid = helper.browser.processIdentifier
        unlockChecks.forEach { $0.cancel() }
        unlockChecks = [0.6, 1.2, 2.5, 5.0].map { delay in
            let item = DispatchWorkItem { [weak self] in
                guard let self, isAlive(browserPid) else { return }
                if !isAlive(helper.pid) || findCard(in: [helper.pid]) == nil {
                    self.unlockChecks.forEach { $0.cancel() }
                    self.setUnlocked(browserPid, helper.browserName)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            return item
        }
    }

    // MARK: - Typing

    /// Types the helper's code into the browser that started that helper, and
    /// stops as soon as any other app comes to the front. With `again`, first
    /// clears the boxes (see `retryCheckDelay`).
    private func type(_ code: String, helper: PasswordsHelper, source: String, again: Bool = false) {
        typing = true
        retryCheck?.cancel(); retryCheck = nil
        let browserPid = helper.browser.processIdentifier
        // A code is being asked for, so this browser is locked (again).
        setUnlocked(browserPid, nil)
        let keys = (again ? Array(repeating: deleteKey, count: clearDeletes) : []) + code.map { keypad[$0]! }
        func step(_ i: Int) {
            if i == keys.count {
                typing = false
                typedCodes[helper.pid] = code
                log("\(source): code typed into \(helper.browserName)\(again ? " (again, after clearing)" : "")")
                watchForUnlock(helper)
                if !again { scheduleRetryCheck(code, helper: helper, source: source) }
                setResult(L("Code filled in", "Kód vyplněn"))
                return
            }
            guard NSWorkspace.shared.frontmostApplication?.processIdentifier == browserPid else {
                typing = false
                log("\(source): \(helper.browserName) left the front — stopped")
                setResult(L("Stopped: the browser left the front", "Přerušeno: prohlížeč přestal být vepředu"))
                NSSound.beep()
                return
            }
            postKey(keys[i])
            DispatchQueue.main.asyncAfter(deadline: .now() + keyDelay) { step(i + 1) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + firstKeyDelay) { step(0) }
    }

    /// Checks once, a moment after typing, whether the code was taken. Types
    /// again only if nothing changed: same browser and same popup window (same
    /// ID and frame) in front, and the card still shows this code. A taken code
    /// changes the popup, so a slow-closing card is not mistaken for a miss.
    private func scheduleRetryCheck(_ code: String, helper: PasswordsHelper, source: String) {
        let browserPid = helper.browser.processIdentifier
        guard let popup = frontWindow(of: browserPid) else { return }
        let item = DispatchWorkItem { [weak self] in
            guard let self, !self.typing, self.unlocked[browserPid] == nil,
                  NSWorkspace.shared.frontmostApplication?.processIdentifier == browserPid,
                  frontWindow(of: browserPid) == popup,
                  findCard(in: [helper.pid])?.code == code,
                  checkHelper(helper.pid).helper?.browser.processIdentifier == browserPid else { return }
            log("\(source): the card still asks for the code — clearing the boxes and typing it again")
            self.type(code, helper: helper, source: source, again: true)
        }
        retryCheck = item
        DispatchQueue.main.asyncAfter(deadline: .now() + retryCheckDelay, execute: item)
    }
}
