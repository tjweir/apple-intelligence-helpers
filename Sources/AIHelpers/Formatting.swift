import Foundation

/// Shared output-formatting helpers.
public enum Formatting {
    /// Format a 0...1 value as a percentage string, e.g. "73.2%".
    public static func percent(_ value: Double, decimals: Int = 1) -> String {
        String(format: "%.\(decimals)f%%", value * 100)
    }

    /// A fixed-width bar built from block characters, e.g. "████░░░░░░░░".
    public static func bar(_ value: Double, width: Int = 20,
                          filled: Character = "█", empty: Character = "░") -> String {
        let clamped = min(max(value, 0), 1)
        let count = Int((clamped * Double(width)).rounded())
        return String(repeating: filled, count: count)
            + String(repeating: empty, count: width - count)
    }
}
