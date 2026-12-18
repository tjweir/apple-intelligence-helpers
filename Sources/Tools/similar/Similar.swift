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

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Language for embeddings (default: en).")
    var language: String = "en"

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let (textA, textB) = try Self.resolveTexts(options.file, options.file2)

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

        if options.json {
            try Output.json(SimilarityResult(
                similarity: similarity,
                distance: distance,
                language: language
            ))
        } else {
            let bar = Formatting.bar(similarity)
            let pct = Formatting.percent(similarity)
            print("\(bar) \(pct) similar")
        }
    }

    /// Resolves the two texts to compare. Each side is a file path when given;
    /// a missing side is read from stdin. Similarity is symmetric, so it does not
    /// matter which side the file and the piped text land on.
    private static func resolveTexts(_ fileA: String?, _ fileB: String?) throws -> (String, String) {
        if let fileA, let fileB {
            return (try TextInput.read(from: fileA), try TextInput.read(from: fileB))
        }

        guard let filePath = fileA ?? fileB else {
            throw ValidationError(
                "Provide two text files to compare, or pipe one text via stdin and pass the other as a file."
            )
        }

        let fileText = try TextInput.read(from: filePath)
        let stdinText = try TextInput.read(from: nil)
        return (fileText, stdinText)
    }
}

// MARK: - Models

struct SimilarityResult: Codable {
    let similarity: Double
    let distance: Double
    let language: String
}