import ArgumentParser
import AIHelpers
import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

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

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "JSON schema describing fields to extract, e.g. '{\"name\":\"string\",\"date\":\"string\"}'.")
    var schema: String

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        // Validate that the schema is valid JSON.
        guard let schemaData = schema.data(using: .utf8),
              let schemaDict = try? JSONSerialization.jsonObject(with: schemaData) as? [String: Any]
        else {
            throw ValidationError("Invalid schema. Provide a JSON object like '{\"field\":\"type\"}'.")
        }

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        // Build a dynamic generation schema from the user's field/type mapping.
        let generationSchema = try Self.generationSchema(from: schemaDict)

        let instructions = """
        You are a precise data extractor. Given unstructured text and a set of fields, \
        extract the value for each field. If a field cannot be determined, use an empty string.
        """

        let prompt = """
        Text:
        ---
        \(text)
        ---

        Extract the requested fields.
        """

        let session = LanguageModelSession(instructions: instructions)
        let response = try await session.respond(to: prompt, schema: generationSchema)

        let fields = try Self.parsedFields(from: response.content.jsonString)

        if options.json {
            // Re-encode through the shared JSON pipeline so the output has the
            // same pretty-printed, sorted keys as the other tools.
            let payload = try Output.jsonString(fields)
            print(payload)
        } else {
            print(try Self.textSummary(from: fields))
        }
    }

    /// Builds a `GenerationSchema` from a JSON object mapping field names to type names.
    @available(macOS 26, *)
    private static func generationSchema(from schema: [String: Any]) throws -> GenerationSchema {
        var properties: [DynamicGenerationSchema.Property] = []

        for (field, type) in schema.sorted(by: { $0.key < $1.key }) {
            let property = try Self.property(name: field, type: type)
            properties.append(property)
        }

        let root = DynamicGenerationSchema(name: "ExtractionResult", properties: properties)

        do {
            return try GenerationSchema(root: root, dependencies: [])
        } catch {
            throw ValidationError("Failed to build schema: \(error)")
        }
    }

    /// Maps a user-supplied type string to a `DynamicGenerationSchema.Property`.
    @available(macOS 26, *)
    private static func property(name: String, type: Any) throws -> DynamicGenerationSchema.Property {
        guard let typeString = type as? String else {
            throw ValidationError("Invalid type for '\(name)'. Expected a string like 'string'.")
        }

        let fieldSchema: DynamicGenerationSchema
        switch typeString.lowercased() {
        case "string", "str":
            fieldSchema = DynamicGenerationSchema(type: String.self)
        case "number":
            fieldSchema = DynamicGenerationSchema(type: Double.self)
        case "integer", "int":
            fieldSchema = DynamicGenerationSchema(type: Int.self)
        case "boolean", "bool":
            fieldSchema = DynamicGenerationSchema(type: Bool.self)
        default:
            throw ValidationError("Unsupported type for '\(name)': '\(typeString)'.")
        }

        return DynamicGenerationSchema.Property(name: name, schema: fieldSchema)
    }

    /// Parses the model's JSON reply into a dictionary of field values.
    private static func parsedFields(from jsonString: String) throws -> [String: Any] {
        guard let data = jsonString.data(using: .utf8) else {
            throw ValidationError("Failed to parse model output as JSON.")
        }

        guard let fields = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            throw ValidationError("The model did not return valid JSON.")
        }

        return fields
    }

    /// The plain-text rendering: one "field: value" line per extracted field,
    /// with non-string values rendered the way JSON encodes them.
    private static func textSummary(from fields: [String: Any]) -> String {
        fields
            .sorted { $0.key < $1.key }
            .map { key, value in "\(key): \(value)" }
            .joined(separator: "\n")
    }
}
