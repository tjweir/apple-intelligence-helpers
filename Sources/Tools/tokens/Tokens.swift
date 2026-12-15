import ArgumentParser
import AIHelpers
import Foundation

@main
struct Tokens: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "tokens",
        abstract: "Count words, characters, sentences, and paragraphs.",
        discussion: """
        Reports basic text statistics: word, character, sentence, and paragraph \
        counts, the detected language, and an estimated reading time.

        Reads from a file or stdin.
        """
    )

    @OptionGroup var options: CommonOptions

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let text = try TextInput.read(from: options.file)
        let stats = TextStats.analyze(text)

        if options.json {
            try Output.json(stats)
        } else {
            Output.text("""
            words:        \(stats.words)
            characters:   \(stats.characters)
            sentences:    \(stats.sentences)
            paragraphs:   \(stats.paragraphs)
            language:     \(stats.language)
            reading time: \(stats.readingTime)
            """)
        }
    }
}

// MARK: - Analysis

/// Word/character/sentence/paragraph counts, detected language, and a reading-time estimate.
struct TextStats: Codable {
    let words: Int
    let characters: Int
    let sentences: Int
    let paragraphs: Int
    let language: String
    let readingTime: String

    static func analyze(_ text: String) -> TextStats {
        let words = TextAnalysis.countWords(text)
        return TextStats(
            words: words,
            characters: text.count,
            sentences: TextAnalysis.countUnits(text),
            paragraphs: TextAnalysis.countParagraphs(text),
            language: TextAnalysis.detectLanguage(text),
            readingTime: TextAnalysis.readingTime(wordCount: words)
        )
    }
}
