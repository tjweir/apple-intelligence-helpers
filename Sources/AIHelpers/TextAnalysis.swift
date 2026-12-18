import Foundation
import NaturalLanguage

/// Deterministic, model-free text analysis shared by the CLI tools.
///
/// Word, sentence, paragraph, and syllable counts, a reading-time estimate,
/// and language detection all live here so every tool reports the same numbers
/// for the same input, and the logic is unit-testable without spawning a
/// process.
public enum TextAnalysis {

    /// Average reading speed, in words per minute, for the reading-time estimate.
    public static let wordsPerMinute = 200

    /// Count words by splitting on whitespace and newlines.
    public static func countWords(_ text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
    }

    /// Count how often each distinct word appears in the text.
    ///
    /// Words are lowercased and stripped of surrounding punctuation before
    /// counting, so "Hello," and "hello" land in the same bucket.
    public static func wordFrequencies(_ text: String) -> [String: Int] {
        var counts: [String: Int] = [:]
        for raw in text.split(whereSeparator: { $0.isWhitespace || $0.isNewline }) {
            let word = raw.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
            guard !word.isEmpty else { continue }
            counts[word.lowercased(), default: 0] += 1
        }
        return counts
    }

    /// Word frequencies ordered by count (most frequent first); ties are
    /// broken alphabetically so the output is deterministic.
    public static func wordFrequenciesRanked(_ text: String) -> [(word: String, count: Int)] {
        wordFrequencies(text)
            .sorted {
                $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value
            }
            .map { (word: $0.key, count: $0.value) }
    }

    /// Split into lowercased word tokens by punctuation and whitespace.
    public static func tokenize(_ text: String) -> [String] {
        text.lowercased()
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }

    /// Count how often each sequence of `n` consecutive words occurs in the
    /// text. Keys are the words joined with single spaces.
    public static func ngrams(_ text: String, n: Int) -> [String: Int] {
        guard n > 0 else { return [:] }

        let words = tokenize(text)
        guard words.count >= n, !words.isEmpty else { return [:] }

        var counts: [String: Int] = [:]
        for start in 0...(words.count - n) {
            let gram = words[start..<(start + n)].joined(separator: " ")
            counts[gram, default: 0] += 1
        }
        return counts
    }

    /// Split on any run of the given terminator characters, ignoring empty runs.
    /// Text without a trailing terminator still counts as one unit.
    public static func countUnits(_ text: String,
                                 separators: [String] = [".", "!", "?", "…"]) -> Int {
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

        if currentLength > 0 {
            count += 1
        }

        return count
    }

    /// Count paragraph breaks, which are blank lines between blocks of text.
    public static func countParagraphs(_ text: String) -> Int {
        let blocks = text.components(separatedBy: "\n\n")
        return blocks.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
    }

    /// Estimate syllables by counting vowel groups, with a floor of one per word.
    public static func countSyllables(_ text: String) -> Int {
        text
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(syllableCount)
            .reduce(0, +)
    }

    /// Estimate reading time for a word count, scaled by `wordsPerMinute`.
    public static func readingTime(wordCount: Int) -> String {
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

    /// Use Apple's NaturalLanguage framework to identify the dominant language.
    /// Returns "und" when no language can be determined.
    public static func detectLanguage(_ text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage?.rawValue ?? "und"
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
}
