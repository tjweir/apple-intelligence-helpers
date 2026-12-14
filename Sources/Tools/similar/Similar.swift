import ArgumentParser
import AIHelpers
import NaturalLanguage
import Foundation

@main
struct Similar: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Compare similarity between two texts.",
        discussion: """
        Uses Apple's NaturalLanguage sentence embeddings to compute cosine \
        similarity between two pieces of text.

        Provide two file paths, or pipe one text via stdin and pass the other as a file.
        """
    )

    @Argument(help: "First text file.")
    var fileA: String

    @Argument(help: "Second text file.")
    var fileB: String

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    @Option(name: .long, help: "Language for embeddings (default: en).")
    var language: String = "en"

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let textA = try TextInput.read(from: fileA)
        let textB = try TextInput.read(from: fileB)

        let lang = NLLanguage(rawValue: language)
        guard let embedding = NLEmbedding.sentenceEmbedding(for: lang) else {
            throw ValidationError(
                "Sentence embeddings not available for language '\(language)'. Try 'en'."
            )
        }

        let distance = embedding.distance(between: textA, and: textB)
        // NLEmbedding.distance returns cosine distance (0 = identical, 2 = opposite).
        // Convert to a similarity score in [0, 1].
        let similarity = max(0, 1.0 - distance / 2.0)

        if json {
            try Output.json(SimilarityResult(
                similarity: similarity,
                distance: distance,
                language: language
            ))
        } else {
            let pct = String(format: "%.1f%%", similarity * 100)
            let bar = makeBar(similarity)
            print("\(bar) \(pct) similar")
        }
    }

    private func makeBar(_ value: Double, width: Int = 20) -> String {
        let filled = Int(value * Double(width))
        let empty = width - filled
        return "[" + String(repeating: "█", count: filled) + String(repeating: "░", count: empty) + "]"
    }
}

// MARK: - Models

struct SimilarityResult: Codable {
    let similarity: Double
    let distance: Double
    let language: String
}
