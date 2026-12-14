import ArgumentParser
import AIHelpers
import Foundation

@main
struct Simplify: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "simplify",
        abstract: "Rewrite text in plain language using on-device Apple Intelligence.",
        discussion: """
        Rewrites the input text in plain language while preserving its meaning. \
        Optionally target a specific grade level.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Target grade level for simpler wording (optional).")
    var level: Int?

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a writing coach. Simplify the text to make it easier to read, \
        while preserving its meaning. Use plain language.
        """

        let levelGuide: String
        if let level {
            levelGuide = "Target a reading level around grade \(level)."
        } else {
            levelGuide = "Use clear, plain language that is easy to read."
        }

        let prompt = """
        \(levelGuide)

        Text to simplify:
        ---
        \(text)
        ---
        """

        let result = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let simplified = result.trimmingCharacters(in: .whitespacesAndNewlines)

        try Output.emit(
            SimplifyResult(
                original: text,
                simplified: simplified,
                level: level
            ),
            asJSON: options.json,
            text: simplified
        )
    }
}

// MARK: - Models

struct SimplifyResult: Codable {
    let original: String
    let simplified: String
    let level: Int?
}
