// Security helpers. Which processes Code Fill reads, and where it types, is
// decided in Browsers.swift: only Apple's genuine Passwords helper, started by
// a supported browser signed by its vendor.

import Foundation
import Security

/// Replaces anything that looks like a verification code with XXXXXX, so
/// diagnostic output can be shared safely.
func redactCodes(_ s: String) -> String {
    s.replacingOccurrences(of: "(?<![0-9])[0-9](?:[\\s\\u00a0\\u2009\\u202f]?[0-9]){5}(?![0-9])",
                           with: "XXXXXX", options: .regularExpression)
}

/// Strips control characters (newlines etc.) from text that goes into the
/// log, so other apps' names cannot forge log lines.
func sanitizeForLog(_ s: String) -> String {
    String(s.unicodeScalars.map { CharacterSet.controlCharacters.contains($0) ? " " : Character($0) })
}

/// This app's designated requirement. With the project certificate it is the
/// same for every release, which is what lets macOS keep the Accessibility
/// permission across updates. An ad-hoc build gives a different one each time.
func ownSignature() -> String? {
    var code: SecCode?
    guard SecCodeCopySelf([], &code) == errSecSuccess, let code else { return nil }
    var staticCode: SecStaticCode?
    guard SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode else { return nil }
    var req: SecRequirement?
    guard SecCodeCopyDesignatedRequirement(staticCode, [], &req) == errSecSuccess, let req else { return nil }
    var text: CFString?
    guard SecRequirementCopyString(req, [], &text) == errSecSuccess, let text else { return nil }
    return text as String
}
