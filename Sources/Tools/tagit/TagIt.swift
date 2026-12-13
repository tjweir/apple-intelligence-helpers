import ArgumentParser
import AIHelpers
import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

@main
struct TagIt: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Generate tags for a block of text using on-device Apple Intelligence.",
        discussion: """
        Analyzes text and produces relevant tags/keywords using Apple's on-device \
        foundation model.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    @Option(name: .long, help: "Maximum number of tags to generate.")
    var max: Int = 10

    @Option(name: .long, help: "Tag style: topics, keywords, hashtags.")
    var style: TagStyle = .topics

    mutating func run() async throws {
        let text = try TextInput.read(from: file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a precise content tagger. Analyze text and produce relevant, \
        specific tags.
        """

        let styleGuide: String
        switch style {
        case .topics:
            styleGuide = "Generate up to \(max) topic tags as lowercase words or short phrases."
        case .keywords:
            styleGuide = "Extract up to \(max) key terms exactly as they appear in the text."
        case .hashtags:
            styleGuide = "Generate up to \(max) hashtag-style tags (no # prefix, use camelCase for multi-word)."
        }

        let prompt = """
        \(styleGuide)

        Text:
        ---
        \(text)
        ---
        """

        let reply = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt,
            as: TagList.self
        )

        let tags: [String] = Array(
            reply.tags
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .prefix(max)
        )

        if json {
            try Output.json(TagResult(tags: tags, style: style.rawValue))
        } else {
            for tag in tags {
                print(tag)
            }
        }
    }
}

// MARK: - Models

enum TagStyle: String, ExpressibleByArgument, Sendable {
    case topics, keywords, hashtags
}

struct TagResult: Codable {
    let tags: [String]
    let style: String
}

// MARK: - Model request types

/// The structured reply the model is asked for.
@available(macOS 26, *)
@Generable
struct TagList {
    @Guide(description: "Relevant tags for the text, most important first, without duplication.")
    var tags: [String]
}
