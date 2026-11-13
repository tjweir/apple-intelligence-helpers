import ArgumentParser
import AIHelpers
import Foundation

@main
struct Summarize: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Summarize text using on-device Apple Intelligence.",
        discussion: """
        Generates a concise summary of the input text using Apple's on-device \
        foundation model. Supports different summary styles and lengths.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    @Option(name: .long, help: "Number of sentences in the summary (approximate).")
    var sentences: Int = 3

    @Option(name: .long, help: "Summary style: brief, detailed, bullets.")
    var style: SummaryStyle = .brief

    mutating func run() async throws {
        let text = try TextInput.read(from: file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a precise text summarizer. Produce clear, accurate summaries \
        that capture the key points of the input text. Never fabricate information.
        """

        let styleGuide: String
        switch style {
        case .brief:
            styleGuide = "Write a concise summary in approximately \(sentences) sentences."
        case .detailed:
            styleGuide = "Write a detailed summary in approximately \(sentences) sentences, preserving important nuances."
        case .bullets:
            styleGuide = "Summarize as \(sentences) bullet points. Use '- ' prefix for each point."
        }

        let prompt = """
        \(styleGuide)

        Text to summarize:
        ---
        \(text)
        ---
        """

        let summary = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        if json {
            try Output.json(SummaryResult(
                summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
                style: style.rawValue,
                inputLength: text.count
            ))
        } else {
            Output.text(summary.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}

// MARK: - Models

enum SummaryStyle: String, ExpressibleByArgument, Sendable {
    case brief, detailed, bullets
}

struct SummaryResult: Codable {
    let summary: String
    let style: String
    let inputLength: Int
}
