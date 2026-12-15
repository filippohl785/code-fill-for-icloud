// App logic: hotkey, watching the card process, auto-fill and typing.
//
// Everything is event-driven, nothing polls:
//   • ⌃⌥⌘C (Carbon hotkey, needs no permission)
//   • AXObserver events from the card process (new window/element/value)
//   • KVO on NSWorkspace.runningApplications (card process started/stopped;
//     Firefox spawns it itself, so didLaunchApplication is never posted)
//   • kqueue process-exit source for the watched process
//   • Firefox activation, Accessibility permission changes

import AppKit
import ApplicationServices
import Carbon.HIToolbox
import ServiceManagement

final class Controller: NSObject, NSApplicationDelegate {
    static let shared = Controller()

    /// Called whenever something the UI shows has changed.
    var onChange: (() -> Void)?

    private(set) var observedPid: pid_t = 0
    private(set) var lastResult: String?

    private var hotKeyRef: EventHotKeyRef?
    private var observer: AXObserver?
    private var flagsMonitor: Any?
    private var flagsTimeout: DispatchWorkItem?
    private var autoWork: [DispatchWorkItem] = []
    private var typing = false
    private var lastCode: String?
    private var burstStart: Date?
    private var quickAttempt: DispatchWorkItem?
    private var lastSkipReason = ""
    /// Firefox process in which a typed code was accepted (Apple's card closed
    /// right after). Cleared when that Firefox quits or asks for a code again.
    private var unlockedFirefoxPid: pid_t = 0
    private var unlockChecks: [DispatchWorkItem] = []
    var isUnlocked: Bool { unlockedFirefoxPid != 0 && isAlive(unlockedFirefoxPid) }
    private var runningAppsObservation: NSKeyValueObservation?
    private var exitSource: DispatchSourceProcess?
    private var attachRetry: DispatchWorkItem?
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

    /// Identities known to show the card: the built-in one plus any learned
    /// through the hotkey (in case Apple ever renames the helper).
    private var cardOwners: Set<String> {
        var s: Set<String> = [knownCardOwner]
        if let learned = UserDefaults.standard.string(forKey: DefaultsKey.cardOwner) { s.insert(learned) }
        return s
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
            attachToKnownOwner()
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
            if self.isTrusted, self.observer == nil {
                log("Accessibility permission granted")
                self.rememberTrustedSignature()
                self.attachToKnownOwner()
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
        guard frontFirefox() != nil else {
            log("hotkey: Firefox is not in front — not typing")
            setResult(L("Firefox was not in front", "Firefox nebyl vepředu"))
            NSSound.beep()
            return
        }
        var pids = onScreenPids()
        if observedPid != 0, let i = pids.firstIndex(of: observedPid) { pids.insert(pids.remove(at: i), at: 0) }
        guard let card = findCard(in: pids) else {
            log("hotkey: card with code not found")
            setResult(L("Card with code not found", "Kartička s kódem nenalezena"))
            NSSound.beep()
            return
        }
        learnOwner(pid: card.pid)
        type(card.code, source: "hotkey")
    }

    // MARK: - Watching the card process

    /// Remembers which process shows the card and starts watching its windows.
    private func learnOwner(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid), let id = identity(of: app) else {
            log("card process (pid \(pid)) has no identity — auto-fill unavailable, hotkey works")
            return
        }
        if !cardOwners.contains(id) {
            UserDefaults.standard.set(id, forKey: DefaultsKey.cardOwner)
            log("learned: the card is shown by \(sanitizeForLog(app.localizedName ?? "?")) [\(sanitizeForLog(id))]")
        }
        if observedPid != pid { attach(to: pid) }
    }

    private func attachToKnownOwner() {
        let owners = cardOwners
        let app = NSWorkspace.shared.runningApplications.first {
            guard let id = identity(of: $0) else { return false }
            return owners.contains(id) && !$0.isTerminated && isAlive($0.processIdentifier)
        }
        if let app, app.processIdentifier != observedPid { attach(to: app.processIdentifier) }
    }

    /// The list of running apps changed: attach to a new card process or
    /// detach from one that ended.
    fileprivate func runningAppsChanged() {
        guard isTrusted else { return }
        if observedPid != 0, !isAlive(observedPid) {
            log("card process ended (pid \(observedPid))")
            detach()
        }
        attachToKnownOwner()
    }

    @objc private func appActivated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let b = app.bundleIdentifier, firefoxBundles.contains(b) else { return }
        runningAppsChanged()
        // The popup may only now have focus — try right away.
        if observedPid != 0 { scheduleAutoAttempts() }
    }

    @objc private func appTerminated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.processIdentifier == unlockedFirefoxPid else { return }
        setUnlocked(nil)
    }

    private func attach(to pid: pid_t, attempt: Int = 0) {
        detach()
        // Never watch a process that only pretends to be the Passwords helper.
        guard isAppleSigned(pid) else {
            log("not watching pid \(pid): not signed by Apple")
            return
        }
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
        if observedPid != pid { lastCode = nil } // new process = new card
        observer = obs
        observedPid = pid

        // A freshly started process may not answer yet — retry a few times
        // with growing pauses, then give up (the hotkey still works).
        if registered == 0 && attempt < 5 {
            let retry = DispatchWorkItem { [weak self] in
                guard let self, self.observedPid == pid, isAlive(pid) else { return }
                self.attach(to: pid, attempt: attempt + 1)
            }
            attachRetry = retry
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 * pow(2, Double(attempt)), execute: retry)
        }

        // The kernel (kqueue) reports the process exit reliably.
        let src = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        src.setEventHandler { [weak self] in
            guard let self, self.observedPid == pid else { return }
            log("card process ended (pid \(pid))")
            self.detach()
        }
        src.resume()
        exitSource = src

        log("watching card process (pid \(pid), events \(registered)/\(notifications.count)\(attempt > 0 ? ", attempt \(attempt + 1)" : ""))")
        onChange?()
        // The window may have appeared before we attached.
        scheduleAutoAttempts()
    }

    private func detach() {
        if let obs = observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)
        }
        let wasWatching = observedPid != 0
        observer = nil
        observedPid = 0
        exitSource?.cancel(); exitSource = nil
        attachRetry?.cancel(); attachRetry = nil
        endBurst()
        if wasWatching { onChange?() }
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
                // Log a reason only if the card with a code really is on screen.
                if !self.lastSkipReason.isEmpty, self.observedPid != 0,
                   let card = findCard(in: [self.observedPid]),
                   card.code != self.lastCode {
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
        guard autoFillEnabled, burstStart != nil, !typing, observedPid != 0, isTrusted else { return }
        // Cheap checks (no Accessibility calls) first, walking the card after.
        guard let firefox = frontFirefox() else { lastSkipReason = "Firefox not in front"; return }
        let popup = firefoxPopupInFront(firefox)
        guard popup.ok else { lastSkipReason = "Firefox front window \(popup.size) is not the popup"; return }
        guard let card = findCard(in: [observedPid]) else { lastSkipReason = ""; return }
        let elapsed = Date().timeIntervalSince(burstStart ?? Date())
        endBurst()
        if card.code == lastCode { return } // already typed this one
        log(String(format: "auto: card found %.2f s after the event (popup %@)", elapsed, popup.size))
        type(card.code, source: "auto")
    }

    // MARK: - Result shown in the menu

    private func setResult(_ text: String) {
        let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short)
        lastResult = "\(text) (\(time))"
        onChange?()
    }

    // MARK: - Unlocked state

    private func setUnlocked(_ firefoxPid: pid_t?) {
        let pid = firefoxPid ?? 0
        guard pid != unlockedFirefoxPid else { return }
        unlockedFirefoxPid = pid
        log(pid != 0 ? "unlocked: the card closed after the code was typed" : "Firefox no longer unlocked")
        onChange?()
    }

    /// After typing, Apple's card closes once the extension accepted the code.
    /// Look for that a few times; if the card stays, the code was not taken.
    private func watchForUnlock(firefoxPid: pid_t, cardPid: pid_t) {
        unlockChecks.forEach { $0.cancel() }
        unlockChecks = [0.6, 1.2, 2.5, 5.0].map { delay in
            let item = DispatchWorkItem { [weak self] in
                guard let self, isAlive(firefoxPid) else { return }
                if !isAlive(cardPid) || findCard(in: [cardPid]) == nil {
                    self.unlockChecks.forEach { $0.cancel() }
                    self.setUnlocked(firefoxPid)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            return item
        }
    }

    // MARK: - Typing

    private func type(_ code: String, source: String) {
        typing = true
        // A code is being asked for, so this Firefox is locked (again).
        setUnlocked(nil)
        let firefoxPid = frontFirefox()?.processIdentifier ?? 0
        let cardPid = observedPid
        let digits = Array(code)
        func step(_ i: Int) {
            if i == digits.count {
                typing = false
                lastCode = code
                log("\(source): code typed")
                if firefoxPid != 0, cardPid != 0 { watchForUnlock(firefoxPid: firefoxPid, cardPid: cardPid) }
                setResult(L("Code filled in", "Kód vyplněn"))
                return
            }
            guard frontFirefox() != nil else {
                typing = false
                log("\(source): Firefox left the front — stopped")
                setResult(L("Stopped: Firefox left the front", "Přerušeno: Firefox přestal být vepředu"))
                NSSound.beep()
                return
            }
            postKey(keypad[digits[i]]!)
            DispatchQueue.main.asyncAfter(deadline: .now() + keyDelay) { step(i + 1) }
        }
        step(0)
    }
}
