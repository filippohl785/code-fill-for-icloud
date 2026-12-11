// Firefox checks and synthetic key presses.

import AppKit

func frontFirefox() -> NSRunningApplication? {
    guard let app = NSWorkspace.shared.frontmostApplication,
          let b = app.bundleIdentifier, firefoxBundles.contains(b) else { return nil }
    return app
}

/// Is Firefox's frontmost window small (the extension popup)? Also returns
/// its size for the log. Uses the window list only — no Accessibility calls
/// into Firefox.
func firefoxPopupInFront(_ firefox: NSRunningApplication) -> (ok: Bool, size: String) {
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                          kCGNullWindowID) as? [[String: Any]] ?? []
    for w in info {  // ordered front to back
        guard (w[kCGWindowOwnerPID as String] as? pid_t) == firefox.processIdentifier,
              (w[kCGWindowAlpha as String] as? Double ?? 1) > 0,
              let b = w[kCGWindowBounds as String] as? NSDictionary,
              let rect = CGRect(dictionaryRepresentation: b) else { continue }
        if rect.width < 60 || rect.height < 60 { continue } // tooltips etc.
        let ok = rect.width <= popupMaxSize.width && rect.height <= popupMaxSize.height
        return (ok, "\(Int(rect.width))×\(Int(rect.height))")
    }
    return (false, "none")
}

/// Is the process alive? (Signal 0 sends nothing, it only checks existence.)
func isAlive(_ pid: pid_t) -> Bool { kill(pid, 0) == 0 || errno == EPERM }

/// Numeric keypad keys: independent of the keyboard layout (e.g. the Czech
/// layout has ěščř… on the top row).
let keypad: [Character: CGKeyCode] = ["0": 82, "1": 83, "2": 84, "3": 85, "4": 86,
                                      "5": 87, "6": 88, "7": 89, "8": 91, "9": 92]

func postKey(_ key: CGKeyCode) {
    let src = CGEventSource(stateID: .hidSystemState)
    for down in [true, false] {
        guard let e = CGEvent(keyboardEventSource: src, virtualKey: key, keyDown: down) else { continue }
        e.flags = .maskNumericPad // explicitly no ⌃/⌥/⌘, just the keypad flag
        e.post(tap: .cghidEventTap)
    }
}

let modifierMask: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand, .maskShift, .maskSecondaryFn]
