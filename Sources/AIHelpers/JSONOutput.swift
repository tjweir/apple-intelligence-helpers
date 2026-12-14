import Foundation

/// Helpers for printing structured output.
public enum Output {

    /// Print a value as pretty-printed JSON.
    public static func json<T: Encodable>(_ value: T) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(value)
        print(String(data: data, encoding: .utf8)!)
    }

    /// Print plain text to stdout (no trailing newline beyond what the string contains).
    public static func text(_ string: String) {
        print(string)
    }

    /// Print either the JSON form of `value` or the plain-text form, depending on `asJSON`.
    public static func emit<T: Encodable>(_ value: T, asJSON: Bool, text: String) throws {
        if asJSON {
            try json(value)
        } else {
            print(text)
        }
    }
}
