// CodeFill — vyplní ověřovací kód rozšíření iCloud Passwords ve Firefoxu.
//
// Kód čte z nativní kartičky "Enable Password AutoFill for Firefox" přes
// Accessibility API (žádný screenshot, žádné OCR) a píše ho simulovanými
// klávesami do popupu rozšíření. Potřebuje jediné oprávnění: Zpřístupnění.
//
// Spouštění:
//   • automaticky: když proces, který kartičku ukazuje, otevře okno
//     (AXObserver — událost, žádný polling). Proces se aplikace naučí při
//     prvním úspěšném použití zkratky.
//   • ručně: ⌃⌥⌘C (Carbon hotkey, nepotřebuje žádné oprávnění).
//
// Diagnostika z Terminálu (Terminál pak potřebuje Zpřístupnění):
//   CodeFill --dump      texty všech oken na obrazovce podle procesů
//   CodeFill --find      najde kartičku a vypíše kód + proces
//   CodeFill --match     texty jednoho okna ze stdin → kód (test logiky)
//   CodeFill --register-login / --unregister-login   přihlašovací položka

import AppKit
import ApplicationServices
import Carbon.HIToolbox
import ServiceManagement

// MARK: - Konfigurace

/// Kartička musí zmiňovat Firefox a zároveň některé z těchto slov.
let anchorWords = ["autofill", "password", "heslo", "hesla", "hesel", "vyplň",
                   "verification", "ověř", "kód", "code"]
/// Kartička je malý dialog; okno s víc texty (chat, e‑mail, web) to není.
let maxCardTexts = 60
let maxNodesPerWindow = 3000
let maxDepth = 25

let firefoxBundles: Set<String> = ["org.mozilla.firefox",
                                   "org.mozilla.firefoxdeveloperedition",
                                   "org.mozilla.nightly"]

/// Pauza mezi číslicemi — šestipolíčkový formulář přesouvá fokus v JS.
let keyDelay = 0.03
/// Každá událost od procesu kartičky spustí pokus za 50 ms (víc událostí
/// rychle po sobě se slije do jednoho). Navíc po první události běží záložní
/// pokusy v těchto časech — kdyby se kartička dokreslovala nebo popup dostal
/// fokus o chvilku později a žádná další událost nepřišla.
let quickAttemptDelay = 0.05
let autoAttemptDelays: [Double] = [0.15, 0.3, 0.5, 0.8, 1.2, 1.8, 2.6, 3.5, 5.0]
/// Automaticky píšeme jen tehdy, když je nejpřednější okno Firefoxu malé
/// (popup rozšíření), ne hlavní okno prohlížeče s webem.
let popupMaxSize = CGSize(width: 800, height: 900)

let ownerDefaultsKey = "cardOwner"

// MARK: - Log (bez kódů)

let logURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Logs/CodeFill.log")
let interactive = isatty(STDERR_FILENO) != 0

func log(_ message: String) {
    let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
    if interactive { FileHandle.standardError.write(line.data(using: .utf8)!) }
    if let h = try? FileHandle(forWritingTo: logURL) {
        h.seekToEndOfFile()
        h.write(line.data(using: .utf8)!)
        try? h.close()
    } else {
        try? line.write(to: logURL, atomically: true, encoding: .utf8)
    }
}

func trimLogIfLarge() {
    let size = (try? FileManager.default.attributesOfItem(atPath: logURL.path)[.size] as? Int) ?? 0
    if size > 512_000 { try? FileManager.default.removeItem(at: logURL) }
}

// MARK: - Čtení kartičky přes Accessibility

func attr(_ el: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(el, name as CFString, &value) == .success ? value : nil
}

/// Texty elementu: hodnota, titulek, popisek.
func texts(of el: AXUIElement) -> [String] {
    var out: [String] = []
    for name in [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute] {
        if let s = attr(el, name as String) as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { out.append(t) }
        }
    }
    return out
}

/// Projde strom okna do hloubky a posbírá texty v pořadí stromu.
func collect(_ root: AXUIElement) -> [String] {
    var out: [String] = []
    var budget = maxNodesPerWindow
    func walk(_ el: AXUIElement, _ depth: Int) {
        guard budget > 0, depth <= maxDepth else { return }
        budget -= 1
        if let role = attr(el, kAXRoleAttribute as String) as? String, role == kAXMenuBarRole as String {
            return
        }
        out.append(contentsOf: texts(of: el))
        if let children = attr(el, kAXChildrenAttribute as String) as? [AXUIElement] {
            for c in children { walk(c, depth + 1) }
        }
    }
    walk(root, 0)
    return out
}

/// Najde kód: "123456", "123 456", "1 2 3 4 5 6" v jednom textu, nebo šest
/// po sobě jdoucích textů po jedné číslici. Část delšího čísla nebere.
func findCode(in strings: [String]) -> String? {
    let six = try! NSRegularExpression(pattern: "(?<![0-9])[0-9]{6}(?![0-9])")
    for s in strings {
        let joined = s.replacingOccurrences(of: "(?<=[0-9])[\\s\\u00a0\\u2009\\u202f]+(?=[0-9])",
                                            with: "", options: .regularExpression)
        let matches = six.matches(in: joined, range: NSRange(joined.startIndex..., in: joined))
        if matches.count == 1, let r = Range(matches[0].range, in: joined) {
            return String(joined[r])
        }
    }
    var run = ""
    for s in strings {
        if s.count == 1, let c = s.first, c.isASCII, c.isNumber {
            run += s
            if run.count == 6 { return run }
        } else {
            run = ""
        }
    }
    return nil
}

func looksLikeCard(_ strings: [String]) -> Bool {
    guard strings.count <= maxCardTexts else { return false }
    let all = strings.joined(separator: " ").lowercased()
    guard all.contains("firefox") else { return false }
    return anchorWords.contains { all.contains($0) }
}

struct Card {
    let code: String
    let pid: pid_t
}

/// Procesy s oknem na obrazovce; systémové agenty (bez Docku) první.
/// Vlastníka okna lze zjistit bez oprávnění k nahrávání obrazovky.
func onScreenPids() -> [pid_t] {
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                          kCGNullWindowID) as? [[String: Any]] ?? []
    var pids: [pid_t] = []
    for w in info {
        if let pid = w[kCGWindowOwnerPID as String] as? pid_t, !pids.contains(pid) { pids.append(pid) }
    }
    func regular(_ p: pid_t) -> Bool { NSRunningApplication(processIdentifier: p)?.activationPolicy == .regular }
    return pids.sorted { !regular($0) && regular($1) }
}

func findCard(in pids: [pid_t], dump: Bool = false) -> Card? {
    for pid in pids {
        let app = NSRunningApplication(processIdentifier: pid)
        let bundle = app?.bundleIdentifier ?? ""
        if firefoxBundles.contains(bundle) { continue } // popup je ve Firefoxu, kód ne
        if pid == getpid() { continue }

        let el = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(el, 0.3) // zaseklá aplikace nás nezdrží
        let windows = (attr(el, kAXChildrenAttribute as String) as? [AXUIElement]) ?? []
        if dump { print("=== pid \(pid)  \(app?.localizedName ?? "?")  [\(bundle)]  \(windows.count) oken") }

        for win in windows {
            let strings = collect(win)
            if dump {
                if strings.isEmpty { continue }
                print("  --- okno: \(strings.count) textů")
                for s in strings.prefix(80) { print("     " + s.replacingOccurrences(of: "\n", with: " ⏎ ")) }
                continue
            }
            if looksLikeCard(strings), let code = findCode(in: strings) {
                return Card(code: code, pid: pid)
            }
        }
    }
    return nil
}

/// Identita procesu pro zapamatování: bundle ID, jinak cesta ke spustitelnému souboru.
func identity(of app: NSRunningApplication) -> String? {
    app.bundleIdentifier ?? app.executableURL?.path
}

func runningApp(withIdentity id: String) -> NSRunningApplication? {
    NSWorkspace.shared.runningApplications.first { identity(of: $0) == id }
}

// MARK: - Firefox a psaní kláves

func frontFirefox() -> NSRunningApplication? {
    guard let app = NSWorkspace.shared.frontmostApplication,
          let b = app.bundleIdentifier, firefoxBundles.contains(b) else { return nil }
    return app
}

/// Je nejpřednější okno Firefoxu malé (popup rozšíření)? Vrací i jeho rozměr.
func firefoxPopupInFront(_ firefox: NSRunningApplication) -> (ok: Bool, size: String) {
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                          kCGNullWindowID) as? [[String: Any]] ?? []
    for w in info {  // seřazeno odpředu dozadu
        guard (w[kCGWindowOwnerPID as String] as? pid_t) == firefox.processIdentifier,
              (w[kCGWindowAlpha as String] as? Double ?? 1) > 0,
              let b = w[kCGWindowBounds as String] as? NSDictionary,
              let rect = CGRect(dictionaryRepresentation: b) else { continue }
        if rect.width < 60 || rect.height < 60 { continue } // tooltipy apod.
        let ok = rect.width <= popupMaxSize.width && rect.height <= popupMaxSize.height
        return (ok, "\(Int(rect.width))×\(Int(rect.height))")
    }
    return (false, "žádné")
}

/// Běží proces? (kill s signálem 0 nic neposílá, jen ověří existenci.)
func isAlive(_ pid: pid_t) -> Bool { kill(pid, 0) == 0 || errno == EPERM }

/// Klávesy numerické klávesnice — nezávisí na rozložení (česká klávesnice
/// má na horní řadě ěščř…).
let keypad: [Character: CGKeyCode] = ["0": 82, "1": 83, "2": 84, "3": 85, "4": 86,
                                      "5": 87, "6": 88, "7": 89, "8": 91, "9": 92]

func postKey(_ key: CGKeyCode) {
    let src = CGEventSource(stateID: .hidSystemState)
    for down in [true, false] {
        guard let e = CGEvent(keyboardEventSource: src, virtualKey: key, keyDown: down) else { continue }
        e.flags = .maskNumericPad // explicitně: žádné ⌃/⌥/⌘, jen numerická klávesnice
        e.post(tap: .cghidEventTap)
    }
}

let modifierMask: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand, .maskShift, .maskSecondaryFn]

// MARK: - Aplikace

final class Controller: NSObject, NSApplicationDelegate {
    static let shared = Controller()

    private var hotKeyRef: EventHotKeyRef?
    private var observer: AXObserver?
    private var observedPid: pid_t = 0
    private var flagsMonitor: Any?
    private var flagsTimeout: DispatchWorkItem?
    private var autoWork: [DispatchWorkItem] = []
    private var typing = false
    private var lastCode: String?
    private var burstStart: Date?
    private var quickAttempt: DispatchWorkItem?
    private var lastSkipReason = ""
    private var runningAppsObservation: NSKeyValueObservation?
    private var exitSource: DispatchSourceProcess?
    private var attachRetry: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        trimLogIfLarge()
        log("start")
        registerHotKey()

        // Proces kartičky spouští Firefox sám (native messaging host), takže
        // didLaunchApplicationNotification pro něj nepřijde. Seznam běžících
        // aplikací ho ale obsahuje a jeho změny jdou sledovat přes KVO.
        runningAppsObservation = NSWorkspace.shared.observe(\.runningApplications) { _, _ in
            DispatchQueue.main.async { Controller.shared.runningAppsChanged() }
        }
        // Pojistka: při přepnutí do Firefoxu zkontrolujeme, že jsme připojení.
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(appActivated(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)
        // Systém pošle tuto notifikaci, když se změní seznam v Zpřístupnění.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(accessibilityChanged),
            name: NSNotification.Name("com.apple.accessibility.api"), object: nil)

        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if AXIsProcessTrustedWithOptions(opts) {
            attachToKnownOwner()
        } else {
            log("čekám na oprávnění Zpřístupnění")
        }
    }

    // MARK: hotkey ⌃⌥⌘C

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
        log(status == noErr ? "zkratka ⌃⌥⌘C zaregistrována" : "zkratku ⌃⌥⌘C nelze zaregistrovat (\(status))")
    }

    fileprivate func hotKeyReleased() {
        guard !typing, flagsMonitor == nil else { return }
        // Simulované číslice se nesmí potkat s drženým ⌃/⌥/⌘: počkáme na puštění
        // (jednorázový monitor, max. 2 s — žádné dotazování ve smyčce).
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
            log("zkratka: modifikátory drženy přes 2 s — zrušeno")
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
        guard AXIsProcessTrusted() else {
            log("zkratka: chybí oprávnění Zpřístupnění")
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(opts)
            NSSound.beep()
            return
        }
        guard frontFirefox() != nil else {
            log("zkratka: vepředu není Firefox — nic nepíšu")
            NSSound.beep()
            return
        }
        var pids = onScreenPids()
        if observedPid != 0, let i = pids.firstIndex(of: observedPid) { pids.insert(pids.remove(at: i), at: 0) }
        guard let card = findCard(in: pids) else {
            log("zkratka: kartička s kódem nenalezena")
            NSSound.beep()
            return
        }
        learnOwner(pid: card.pid)
        type(card.code, source: "zkratka")
    }

    // MARK: automatické spuštění

    /// Zapamatuje si proces, který kartičku ukazuje, a začne sledovat jeho okna.
    private func learnOwner(pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid), let id = identity(of: app) else {
            log("proces kartičky (pid \(pid)) nemá identitu — automatika nepůjde, zkratka ano")
            return
        }
        if UserDefaults.standard.string(forKey: ownerDefaultsKey) != id {
            UserDefaults.standard.set(id, forKey: ownerDefaultsKey)
            log("naučeno: kartičku ukazuje \(app.localizedName ?? "?") [\(id)]")
        }
        if observedPid != pid { attach(to: pid) }
    }

    private func attachToKnownOwner(quiet: Bool = false) {
        guard let id = UserDefaults.standard.string(forKey: ownerDefaultsKey) else {
            if !quiet { log("proces kartičky zatím neznám — poprvé použij ⌃⌥⌘C") }
            return
        }
        if let app = runningApp(withIdentity: id), !app.isTerminated, isAlive(app.processIdentifier) {
            if app.processIdentifier != observedPid { attach(to: app.processIdentifier) }
        } else if !quiet {
            log("proces kartičky [\(id)] neběží — počkám, až se spustí")
        }
    }

    /// Změnil se seznam běžících aplikací: připojit se k novému procesu
    /// kartičky, nebo se odpojit od skončeného.
    fileprivate func runningAppsChanged() {
        guard AXIsProcessTrusted() else { return }
        if observedPid != 0, !isAlive(observedPid) {
            log("proces kartičky skončil (pid \(observedPid))")
            detach()
        }
        attachToKnownOwner(quiet: true)
    }

    @objc private func appActivated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let b = app.bundleIdentifier, firefoxBundles.contains(b) else { return }
        runningAppsChanged()
        // Popup mohl dostat fokus až teď — zkusit kód hned.
        if observedPid != 0 { scheduleAutoAttempts() }
    }

    private func attach(to pid: pid_t, attempt: Int = 0) {
        detach()
        var obs: AXObserver?
        let err = AXObserverCreate(pid, { _, _, notification, _ in
            Controller.shared.cardOwnerEvent(notification as String)
        }, &obs)
        guard err == .success, let obs else {
            log("AXObserver pro pid \(pid) selhal (\(err.rawValue))")
            return
        }
        let appEl = AXUIElementCreateApplication(pid)
        var registered = 0
        // Na elementu aplikace chytáme události všech jejích prvků: nové okno,
        // nový prvek i změnu hodnoty (text s kódem se doplní).
        let notifications = [kAXWindowCreatedNotification, kAXFocusedWindowChangedNotification,
                             kAXMainWindowChangedNotification, kAXApplicationShownNotification,
                             kAXCreatedNotification, kAXValueChangedNotification]
        for n in notifications {
            if AXObserverAddNotification(obs, appEl, n as CFString, nil) == .success { registered += 1 }
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)
        if observedPid != pid { lastCode = nil } // nový proces = nová kartička
        observer = obs
        observedPid = pid

        // Čerstvě spuštěný proces ještě nemusí odpovídat — zkusíme to znovu
        // (několikrát s rostoucí pauzou, pak to vzdáme; zkratka funguje dál).
        if registered == 0 && attempt < 5 {
            let retry = DispatchWorkItem { [weak self] in
                guard let self, self.observedPid == pid,
                      isAlive(pid) else { return }
                self.attach(to: pid, attempt: attempt + 1)
            }
            attachRetry = retry
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 * pow(2, Double(attempt)), execute: retry)
        }

        // Konec procesu hlídá jádro (kqueue) — spolehlivé i bez notifikací.
        let src = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        src.setEventHandler { [weak self] in
            guard let self, self.observedPid == pid else { return }
            log("proces kartičky skončil (pid \(pid))")
            self.detach()
        }
        src.resume()
        exitSource = src

        log("sleduji okna procesu kartičky (pid \(pid), události \(registered)/\(notifications.count)\(attempt > 0 ? ", pokus \(attempt + 1)" : ""))")
        // Okno mohlo vzniknout dřív, než jsme se připojili.
        scheduleAutoAttempts()
    }

    private func detach() {
        if let obs = observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)
        }
        observer = nil
        observedPid = 0
        exitSource?.cancel(); exitSource = nil
        attachRetry?.cancel(); attachRetry = nil
        endBurst()
    }

    fileprivate func cardOwnerEvent(_ notification: String) {
        scheduleAutoAttempts()
    }

    private func scheduleAutoAttempts() {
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
                // Důvod logujeme, jen když kartička s kódem opravdu je na obrazovce.
                if !self.lastSkipReason.isEmpty, self.observedPid != 0,
                   let card = findCard(in: [self.observedPid]), card.code != self.lastCode {
                    log("auto: kartička je, ale nenapsáno — \(self.lastSkipReason)")
                }
                self.endBurst()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + (autoAttemptDelays.last ?? 0) + 0.1, execute: end)
            autoWork.append(end)
        }
        // Rychlý pokus po každé události; víc událostí naráz se slije do jednoho.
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
        guard burstStart != nil, !typing, observedPid != 0, AXIsProcessTrusted() else { return }
        // Levné kontroly (bez Accessibility) první, procházení kartičky až pak.
        guard let firefox = frontFirefox() else { lastSkipReason = "vepředu není Firefox"; return }
        let popup = firefoxPopupInFront(firefox)
        guard popup.ok else { lastSkipReason = "přední okno Firefoxu \(popup.size) není popup"; return }
        guard let card = findCard(in: [observedPid]) else { lastSkipReason = ""; return }
        let elapsed = Date().timeIntervalSince(burstStart ?? Date())
        endBurst()
        if card.code == lastCode { return } // tenhle kód už jsme psali
        log(String(format: "auto: kartička nalezena %.2f s po události (popup %@)", elapsed, popup.size))
        type(card.code, source: "auto")
    }

    @objc private func accessibilityChanged() {
        // Změna se do AXIsProcessTrusted propisuje s malým zpožděním.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self, AXIsProcessTrusted(), self.observer == nil else { return }
            log("oprávnění Zpřístupnění uděleno")
            self.attachToKnownOwner()
        }
    }

    // MARK: psaní

    private func type(_ code: String, source: String) {
        typing = true
        let digits = Array(code)
        func step(_ i: Int) {
            if i == digits.count {
                typing = false
                lastCode = code
                log("\(source): kód napsán")
                return
            }
            guard frontFirefox() != nil else {
                typing = false
                log("\(source): Firefox přestal být vepředu — přerušeno")
                NSSound.beep()
                return
            }
            postKey(keypad[digits[i]]!)
            DispatchQueue.main.asyncAfter(deadline: .now() + keyDelay) { step(i + 1) }
        }
        step(0)
    }
}

// MARK: - Vstupní bod

let args = CommandLine.arguments

if args.contains("--match") {
    var lines: [String] = []
    while let l = readLine() { if !l.isEmpty { lines.append(l) } }
    if looksLikeCard(lines), let code = findCode(in: lines) { print(code); exit(0) }
    exit(2)
}

if args.contains("--dump") || args.contains("--find") {
    guard AXIsProcessTrusted() else {
        FileHandle.standardError.write("Chybí oprávnění Zpřístupnění pro Terminál.\n".data(using: .utf8)!)
        exit(5)
    }
    if args.contains("--dump") { _ = findCard(in: onScreenPids(), dump: true); exit(0) }
    guard let card = findCard(in: onScreenPids()) else { print("kartička nenalezena"); exit(2) }
    let app = NSRunningApplication(processIdentifier: card.pid)
    print("\(card.code)  ← pid \(card.pid) \(app?.localizedName ?? "?") [\(app.flatMap(identity) ?? "?")]")
    exit(0)
}

if args.contains("--register-login") || args.contains("--unregister-login") {
    do {
        if args.contains("--register-login") {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
        print("OK (stav: \(SMAppService.mainApp.status.rawValue))")
        exit(0)
    } catch {
        FileHandle.standardError.write("\(error.localizedDescription)\n".data(using: .utf8)!)
        exit(1)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.delegate = Controller.shared
app.run()
