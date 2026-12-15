import ArgumentParser
import AIHelpers
import Foundation

@main
struct Readability: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "readability",
        abstract: "Estimate readability with the Flesch-Kincaid grade level.",
        discussion: """
        Reports the Flesch-Kincaid grade level for a passage, along with the \
        detected language, average sentence and word length, and reading time.

        Reads from a file or stdin.
        """
    )

    @OptionGroup var options: CommonOptions

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let text = try TextInput.read(from: options.file)
        let analysis = ReadabilityAnalyzer.analyze(text)

        if options.json {
            try Output.json(analysis)
        } else {
            Output.text("""
            grade level:     \(String(format: "%.1f", analysis.gradeLevel))
            sentences:       \(analysis.sentenceCount)
            words:           \(analysis.wordCount)
            syllables:       \(analysis.syllableCount)
            avg words/sentence: \(String(format: "%.1f", analysis.wordsPerSentence))
            avg syllables/word: \(String(format: "%.2f", analysis.syllablesPerWord))
            language:        \(analysis.language)
            reading time:    \(analysis.readingTime)
            """)
        }
    }
}

// MARK: - Analysis

/// Readability metrics for a passage, using the Flesch-Kincaid formula.
struct ReadabilityAnalysis: Codable {
    let gradeLevel: Double
    let sentenceCount: Int
    let wordCount: Int
    let syllableCount: Int
    let wordsPerSentence: Double
    let syllablesPerWord: Double
    let language: String
    let readingTime: String
}

private enum ReadabilityAnalyzer {
    /// Flesch-Kincaid grade level:
    /// 0.39 * (words / sentences) + 11.8 * (syllables / words) - 15.59
    static func analyze(_ text: String) -> ReadabilityAnalysis {
        let sentences = TextAnalysis.countUnits(text)
        let words = TextAnalysis.countWords(text)
        let syllables = TextAnalysis.countSyllables(text)

        guard words > 0, sentences > 0 else {
            return ReadabilityAnalysis(
                gradeLevel: 0.0,
                sentenceCount: 0,
                wordCount: 0,
                syllableCount: 0,
                wordsPerSentence: 0.0,
                syllablesPerWord: 0.0,
                language: TextAnalysis.detectLanguage(text),
                readingTime: "0 min"
            )
        }

        let gradeLevel = 0.39 * Double(words) / Double(sentences)
            + 11.8 * Double(syllables) / Double(words)
            - 15.59

        return ReadabilityAnalysis(
            gradeLevel: max(gradeLevel, 0.0),
            sentenceCount: sentences,
            wordCount: words,
            syllableCount: syllables,
            wordsPerSentence: Double(words) / Double(sentences),
            syllablesPerWord: Double(syllables) / Double(words),
            language: TextAnalysis.detectLanguage(text),
            readingTime: TextAnalysis.readingTime(wordCount: words)
        )
    }
}
