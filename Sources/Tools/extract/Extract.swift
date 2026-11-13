import ArgumentParser
import AIHelpers
import Foundation

@main
struct Extract: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Extract structured data from unstructured text using on-device Apple Intelligence.",
        discussion: """
        Given a JSON schema of fields you want, extracts values from unstructured \
        text like receipts, emails, or documents.

        Example:
          echo "Lunch at Café Roma, Jan 5 2025, total $42.50" | \\
            extract --schema '{"vendor":"string","date":"string","amount":"string"}'

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Option(name: .long, help: "JSON schema describing fields to extract, e.g. '{\"name\":\"string\",\"date\":\"string\"}'.")
    var schema: String

    mutating func run() async throws {
        let text = try TextInput.read(from: file)

        // Validate that the schema is valid JSON.
        guard let schemaData = schema.data(using: .utf8),
              let schemaDict = try? JSONSerialization.jsonObject(with: schemaData) as? [String: Any]
        else {
            throw ValidationError("Invalid schema. Provide a JSON object like '{\"field\":\"type\"}'.")
        }

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let fields = schemaDict.keys.sorted().joined(separator: ", ")

        let instructions = """
        You are a precise data extractor. Given unstructured text and a set of fields, \
        extract the values for each field. Return ONLY valid JSON matching the requested \
        schema. If a field cannot be determined, use null.
        """

        let prompt = """
        Extract these fields: \(fields)

        Schema: \(schema)

        Text:
        ---
        \(text)
        ---

        Return ONLY a JSON object with the extracted values.
        """

        let response = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        // Try to parse and re-format the JSON for consistent output.
        let cleaned = response.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = cleaned.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data),
           let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]) {
            print(String(data: pretty, encoding: .utf8)!)
        } else {
            // Fall back to raw output if it's not valid JSON.
            print(cleaned)
        }
    }
}
