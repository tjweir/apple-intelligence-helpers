import Foundation

/// Helpers for printing structured output.
///
/// Both encoders use the same formatting options, so every tool emits JSON in
/// the same shape: pretty-printed, sorted keys, unescaped slashes.
public enum Output {

    /// The shared JSON formatting options, used by both encoders below.
    private static let encoderOptions: JSONEncoder.OutputFormatting =
        [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    private static let serializationOptions: JSONSerialization.WritingOptions =
        [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]

    /// Encode a value using the shared formatting.
    static func jsonString<T: Encodable>(_ value: T) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = encoderOptions
        let data = try encoder.encode(value)
        return String(decoding: data, as: UTF8.self)
    }

    /// Re-encode an already-parsed JSON object using the shared formatting.
    ///
    /// Used when the bytes come back from somewhere else (a model reply, an
    /// external tool) and need to be normalized into the same shape as the
    /// other tools' output.
    public static func jsonString(_ object: Any) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: object, options: serializationOptions)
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
