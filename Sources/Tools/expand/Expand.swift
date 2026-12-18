import ArgumentParser
import AIHelpers
import Foundation

@main
struct Expand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "expand",
        abstract: "Expand notes or bullet points into fuller prose using on-device Apple Intelligence.",
        discussion: """
        Stretches the input text into expanded prose: bullet points become \
        paragraphs, rough notes become a memo. The inverse of simplify.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Target length in words (approximate, optional).")
    var target: Int?

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        if let target, target < 1 {
            throw ValidationError("--target must be at least 1.")
        }

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a precise writing assistant. Expand the input into clear, \
        well-formed prose while preserving its meaning and facts. Never \
        fabricate information that is not in the input.
        """

        var expansionGuide = """
        Turn the input into flowing prose. If it is a list of points, weave \
        them into complete sentences; if it is a note, polish it into a memo.
        """

        if let target {
            expansionGuide += """

            Aim for approximately \(target) words.
            """
        }

        let prompt = """
        \(instructions)

        \(expansionGuide)

        Text to expand:
        ---
        \(text)
        ---
        """

        let result = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let expanded = result.trimmingCharacters(in: .whitespacesAndNewlines)

        try Output.emit(
            ExpandResult(
                original: text,
                expanded: expanded,
                targetWords: target
            ),
            asJSON: options.json,
            text: expanded
        )
    }
}

// MARK: - Models

struct ExpandResult: Codable {
    let original: String
    let expanded: String
    let targetWords: Int?
}