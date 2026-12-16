// The browser's popup window and synthetic key presses.

import AppKit

/// Is the browser's frontmost window small (the extension popup)? Also returns
/// its size for the log. Uses the window list only — no Accessibility calls
/// into the browser.
func popupInFront(_ browser: NSRunningApplication) -> (ok: Bool, size: String) {
    guard let w = frontWindow(of: browser.processIdentifier) else { return (false, "none") }
    let ok = w.rect.width <= popupMaxSize.width && w.rect.height <= popupMaxSize.height
    return (ok, "\(Int(w.rect.width))×\(Int(w.rect.height))")
}

struct WindowSnapshot: Equatable {
    let id: CGWindowID
    let rect: CGRect
}

/// The frontmost real window of a process (ID and frame), from the window list.
func frontWindow(of pid: pid_t) -> WindowSnapshot? {
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                          kCGNullWindowID) as? [[String: Any]] ?? []
    for w in info {  // ordered front to back
        guard (w[kCGWindowOwnerPID as String] as? pid_t) == pid,
              (w[kCGWindowAlpha as String] as? Double ?? 1) > 0,
              let id = w[kCGWindowNumber as String] as? CGWindowID,
              let b = w[kCGWindowBounds as String] as? NSDictionary,
              let rect = CGRect(dictionaryRepresentation: b) else { continue }
        if rect.width < 60 || rect.height < 60 { continue } // tooltips etc.
        return WindowSnapshot(id: id, rect: rect)
    }
    return nil
}

/// Is the process alive? (Signal 0 sends nothing, it only checks existence.)
func isAlive(_ pid: pid_t) -> Bool { kill(pid, 0) == 0 || errno == EPERM }

/// Numeric keypad keys: independent of the keyboard layout (e.g. the Czech
/// layout has ěščř… on the top row).
let keypad: [Character: CGKeyCode] = ["0": 82, "1": 83, "2": 84, "3": 85, "4": 86,
                                      "5": 87, "6": 88, "7": 89, "8": 91, "9": 92]

/// Delete (Backspace), used only to clear the code boxes before typing again.
let deleteKey: CGKeyCode = 51

func postKey(_ key: CGKeyCode) {
    let src = CGEventSource(stateID: .hidSystemState)
    for down in [true, false] {
        guard let e = CGEvent(keyboardEventSource: src, virtualKey: key, keyDown: down) else { continue }
        // Explicitly no ⌃/⌥/⌘; digits carry just the keypad flag.
        e.flags = key == deleteKey ? [] : .maskNumericPad
        e.post(tap: .cghidEventTap)
    }
}

let modifierMask: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand, .maskShift, .maskSecondaryFn]
