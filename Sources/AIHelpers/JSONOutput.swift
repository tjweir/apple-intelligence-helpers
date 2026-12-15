import Foundation

/// Helpers for printing structured output.
public enum Output {

    /// The shared JSON encoding: pretty-printed, sorted keys, unescaped slashes.
    static func jsonString<T: Encodable>(_ value: T) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(value)
        return String(decoding: data, as: UTF8.self)
    }

    /// Print a value as pretty-printed JSON.
    public static func json<T: Encodable>(_ value: T) throws {
        print(try jsonString(value))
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
