import ArgumentParser
import AIHelpers
import NaturalLanguage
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

    /// Average reading speed, in words per minute, for the reading-time estimate.
    private static let wordsPerMinute = 200

    static func analyze(_ text: String) -> TextStats {
        let words = countWords(text)
        return TextStats(
            words: words,
            characters: text.count,
            sentences: countUnits(text, separators: [".", "!", "?", "…"]),
            paragraphs: countParagraphs(text),
            language: detectLanguage(text),
            readingTime: readingTime(wordCount: words)
        )
    }

    /// Use Apple's NaturalLanguage framework to identify the dominant language.
    /// Returns "und" when no language can be determined.
    private static func detectLanguage(_ text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage?.rawValue ?? "und"
    }

    /// Treat newlines and sentence terminators as separators, so whitespace and
    /// paragraph breaks both end a sentence.
    private static func countWords(_ text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
    }

    /// Split on any run of the given terminator characters, ignoring empty runs.
    private static func countUnits(_ text: String, separators: [String]) -> Int {
        var count = 0
        var currentLength = 0

        for character in text {
            if separators.contains(String(character)) {
                if currentLength > 0 {
                    count += 1
                    currentLength = 0
                }
            } else {
                currentLength += 1
            }
        }

        // Text without a trailing terminator still counts as one unit.
        if currentLength > 0 {
            count += 1
        }

        return count
    }

    /// Count paragraph breaks, which are blank lines between blocks of text.
    private static func countParagraphs(_ text: String) -> Int {
        let blocks = text.components(separatedBy: "\n\n")
        return blocks.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
    }

    private static func readingTime(wordCount: Int) -> String {
        guard wordCount > 0 else { return "0 min" }

        let minutes = Double(wordCount) / Double(wordsPerMinute)

        if minutes < 1 {
            let seconds = Int((minutes * 60).rounded())
            return "\(max(seconds, 1)) sec"
        }

        if minutes < 60 {
            return "\(Int(minutes.rounded())) min"
        }

        let hours = Int(minutes) / 60
        let remainder = Int(minutes) % 60
        return remainder > 0 ? "\(hours) hr \(remainder) min" : "\(hours) hr"
    }
}
