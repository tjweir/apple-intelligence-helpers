import ArgumentParser
import AIHelpers
import Foundation

@main
struct Outline: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "outline",
        abstract: "Generate an outline from text using on-device Apple Intelligence.",
        discussion: """
        Generates a structured outline from the input text using Apple's on-device \
        foundation model.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @OptionGroup var options: CommonOptions

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a writing assistant that creates clear, well-structured outlines. \
        Identify the main sections and key points of the text.
        """

        let prompt = """
        Create an outline of the following text, showing the main sections and \
        key points:

        Text:
        ---
        \(text)
        ---
        """

        let result = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let outlineText = result.trimmingCharacters(in: .whitespacesAndNewlines)

        try Output.emit(
            OutlineResult(
                outline: outlineText,
                inputLength: text.count
            ),
            asJSON: options.json,
            text: outlineText
        )
    }
}

// MARK: - Models

struct OutlineResult: Codable {
    let outline: String
    let inputLength: Int
}
