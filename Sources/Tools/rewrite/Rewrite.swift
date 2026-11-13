import ArgumentParser
import AIHelpers
import Foundation

@main
struct Rewrite: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Rewrite text in a different tone using on-device Apple Intelligence.",
        discussion: """
        Rewrites input text while preserving its meaning but changing its tone \
        or style. Useful for adapting content for different audiences.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    @Option(name: .long, help: "Target tone: professional, casual, concise, friendly, academic.")
    var tone: Tone = .concise

    mutating func run() async throws {
        let text = try TextInput.read(from: file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a skilled writer. Rewrite the given text to match the requested \
        tone while preserving its core meaning. Return ONLY the rewritten text \
        with no preamble or explanation.
        """

        let toneGuide: String
        switch tone {
        case .professional:
            toneGuide = "Rewrite in a formal, professional tone suitable for business communication."
        case .casual:
            toneGuide = "Rewrite in a relaxed, conversational tone."
        case .concise:
            toneGuide = "Rewrite to be as concise as possible while keeping all key information."
        case .friendly:
            toneGuide = "Rewrite in a warm, approachable, friendly tone."
        case .academic:
            toneGuide = "Rewrite in a formal academic tone with precise language."
        }

        let prompt = """
        \(toneGuide)

        Text to rewrite:
        ---
        \(text)
        ---
        """

        let result = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let rewritten = result.trimmingCharacters(in: .whitespacesAndNewlines)

        if json {
            try Output.json(RewriteResult(
                original: text,
                rewritten: rewritten,
                tone: tone.rawValue
            ))
        } else {
            Output.text(rewritten)
        }
    }
}

// MARK: - Models

enum Tone: String, ExpressibleByArgument, Sendable {
    case professional, casual, concise, friendly, academic
}

struct RewriteResult: Codable {
    let original: String
    let rewritten: String
    let tone: String
}
