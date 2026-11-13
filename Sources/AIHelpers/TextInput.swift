import Foundation
import ArgumentParser

/// Common input handling: read from a file argument, or stdin if no file given.
public struct TextInput: Sendable {

    /// Reads text from the given file path, or from stdin if `nil`.
    public static func read(from path: String?) throws -> String {
        if let path {
            let url = URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
            return try String(contentsOf: url, encoding: .utf8)
        }

        // Read from stdin
        var lines: [String] = []
        while let line = readLine(strippingNewline: false) {
            lines.append(line)
        }
        let text = lines.joined()
        guard !text.isEmpty else {
            throw ValidationError("No input provided. Pass a file path or pipe text via stdin.")
        }
        return text
    }
}
