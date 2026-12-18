import Foundation

/// Script transforms shared by the CLI tools, wrapping on-device string
/// transforms so the same conversion applies everywhere.
public enum Transliteration {

    /// Transforms a text from one script to another, or strips diacritics.
    ///
    /// The transform names follow the CoreFoundation convention: "<source>-<target>",
    /// e.g. "cyrillic-latin", "greek-latin", "hangul-latin", or "latin-ascii" to
    /// strip diacritics and produce ASCII-only text.
    public static func transform(_ text: String, _ transform: String) -> String {
        let mutable = NSMutableString(string: text) as CFMutableString
        var range = CFRange(location: 0, length: CFStringGetLength(mutable))
        let ok = CFStringTransform(mutable, &range, transform as CFString, false)
        return ok ? mutable as String : text
    }

    /// Returns true if the requested transform name is a CoreFoundation transform.
    ///
    /// Used to validate the transform option so an unknown transform is a clear
    /// error rather than a silent no-op.
    public static func isSupported(_ transform: String) -> Bool {
        guard !transform.isEmpty else { return false }
        let mutable = NSMutableString(string: "") as CFMutableString
        var range = CFRange(location: 0, length: 0)
        return CFStringTransform(mutable, &range, transform as CFString, false)
    }
}