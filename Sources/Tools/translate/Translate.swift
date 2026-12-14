import ArgumentParser
import AIHelpers
import Foundation

@main
struct Translate: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "translate",
        abstract: "Translate text using on-device Apple Intelligence.",
        discussion: """
        Translates the input text to the target language using Apple's on-device \
        foundation model.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Target language code, e.g. 'fr', 'es', 'en'.")
    var to: String

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a professional translator. Translate the text into the target \
        language. Preserve names, dates, and formatting. Return ONLY the translation \
        with no preamble, delimiters, or explanation.
        """

        let prompt = """
        Translate into the following language: \(to)

        Text:
        ---
        \(text)
        ---
        """

        let translation = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let translated = ModelOutput.strippingDelimiters(translation)

        try Output.emit(
            TranslateResult(
                original: text,
                translated: translated,
                targetLanguage: to
            ),
            asJSON: options.json,
            text: translated
        )
    }
}

// MARK: - Models

struct TranslateResult: Codable {
    let original: String
    let translated: String
    let targetLanguage: String
}
