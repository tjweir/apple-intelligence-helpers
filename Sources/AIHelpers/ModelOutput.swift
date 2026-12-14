import Foundation

/// Helpers for normalizing raw text returned by the on-device model.
///
/// The foundation model occasionally echoes back structural markup from the
/// prompt (for example the `---` delimiters used to wrap the input text).
/// These helpers strip that noise so the emitted output is clean.
public enum ModelOutput {

    /// Removes fence-style delimiter lines (`---`, `===`, ``` ``` ```) that the
    /// model may echo from the prompt, then trims surrounding whitespace.
    ///
    /// Interior delimiter lines are preserved: only leading and trailing runs of
    /// delimiter lines are removed, so legitimate content is never touched.
    public static func strippingDelimiters(_ text: String) -> String {
        var lines = text.components(separatedBy: "\n")

        func isDelimiter(_ line: String) -> Bool {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            return trimmed == "---" || trimmed == "===" || trimmed == "***"
                || trimmed.hasPrefix("```")
        }

        // Drop leading delimiter lines.
        while let first = lines.first, isDelimiter(first) {
            lines.removeFirst()
        }
        // Drop trailing delimiter lines.
        while let last = lines.last, isDelimiter(last) {
            lines.removeLast()
        }

        return lines.joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
