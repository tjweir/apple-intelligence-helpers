import ArgumentParser
import AIHelpers
import Foundation

@main
struct Title: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "title",
        abstract: "Generate titles for text using on-device Apple Intelligence.",
        discussion: """
        Generates candidate titles for the input text using Apple's on-device \
        foundation model.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Number of titles to generate.")
    var count: Int = 5

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        guard count >= 1 else {
            throw ValidationError("--count must be at least 1.")
        }

        let instructions = """
        You are a title generator. You produce short, descriptive titles for text. \
        Return only the titles, one per line, with no numbering or preamble.
        """

        let prompt = """
        Generate \(count) titles for the following text, one per line:

        Text:
        ---
        \(text)
        ---
        """

        let response = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let titles = response
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .prefix(count)

        if options.json {
            try Output.json(TitleResult(titles: Array(titles)))
        } else {
            for title in titles {
                Output.text(title)
            }
        }
    }
}

// MARK: - Models

struct TitleResult: Codable {
    let titles: [String]
}
