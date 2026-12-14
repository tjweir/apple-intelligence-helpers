import ArgumentParser
import AIHelpers
import NaturalLanguage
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
    /// Average reading speed, in words per minute, for the reading-time estimate.
    private static let wordsPerMinute = 200

    /// Flesch-Kincaid grade level:
    /// 0.39 * (words / sentences) + 11.8 * (syllables / words) - 15.59
    static func analyze(_ text: String) -> ReadabilityAnalysis {
        let sentences = countUnits(text, separators: [".", "!", "?", "…"])
        let words = countWords(text)
        let syllables = countSyllables(text)

        guard words > 0, sentences > 0 else {
            return ReadabilityAnalysis(
                gradeLevel: 0.0,
                sentenceCount: 0,
                wordCount: 0,
                syllableCount: 0,
                wordsPerSentence: 0.0,
                syllablesPerWord: 0.0,
                language: detectLanguage(text),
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

    /// Count words by splitting on whitespace and newlines.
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

    /// Estimate syllables by counting vowel groups, with a floor of one per word.
    private static func countSyllables(_ text: String) -> Int {
        text
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(syllableCount)
            .reduce(0, +)
    }

    /// Count vowel groups in a single word.
    private static func syllableCount(_ word: Substring) -> Int {
        let lowercase = word.lowercased()
        var syllableCount = 0
        var previousWasVowel = false

        for character in lowercase {
            let isVowel = character == "a" || character == "e" || character == "i"
                || character == "o" || character == "u" || character == "y"

            if isVowel {
                if !previousWasVowel {
                    syllableCount += 1
                }
                previousWasVowel = true
            } else {
                previousWasVowel = false
            }
        }

        return syllableCount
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
