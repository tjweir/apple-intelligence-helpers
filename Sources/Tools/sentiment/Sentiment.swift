import ArgumentParser
import AIHelpers
import NaturalLanguage
import Foundation

@main
struct Sentiment: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Analyze the sentiment of text.",
        discussion: """
        Returns a sentiment score from -1.0 (very negative) to +1.0 (very positive), \
        along with a human-readable label.

        Reads from a file or stdin.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    @Flag(name: .long, help: "Analyze per-sentence instead of the whole text.")
    var perSentence = false

    mutating func run() throws {
        let text = try TextInput.read(from: file)

        if perSentence {
            let results = analyzeSentences(text)
            if json {
                try Output.json(results)
            } else {
                for r in results {
                    let icon = sentimentIcon(r.score)
                    print("\(icon) [\(String(format: "%+.2f", r.score))] \(r.sentence)")
                }
            }
        } else {
            let score = analyzeOverall(text)
            let label = sentimentLabel(score)
            if json {
                try Output.json(SentimentResult(score: score, label: label))
            } else {
                let icon = sentimentIcon(score)
                print("\(icon) \(label) (\(String(format: "%+.2f", score)))")
            }
        }
    }

    // MARK: - Analysis

    /// Overall sentiment as a word-count-weighted average of per-sentence scores.
    ///
    /// NLTagger scores one unit at a time, so tagging a single index would judge
    /// the whole document by whichever unit happened to start there.
    private func analyzeOverall(_ text: String) -> Double {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text

        var totalScore = 0.0
        var totalWords = 0

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .sentence,
            scheme: .sentimentScore,
            options: [.omitWhitespace]
        ) { tag, range in
            let words = text[range].split(whereSeparator: { $0.isWhitespace }).count
            let score = Double(tag?.rawValue ?? "0") ?? 0.0
            totalScore += score * Double(words)
            totalWords += words
            return true
        }

        guard totalWords > 0 else { return 0.0 }
        return totalScore / Double(totalWords)
    }

    private func analyzeSentences(_ text: String) -> [SentenceResult] {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text
        var results: [SentenceResult] = []

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .sentence,
            scheme: .sentimentScore,
            options: [.omitWhitespace]
        ) { tag, range in
            let sentence = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            let score = Double(tag?.rawValue ?? "0") ?? 0.0
            if !sentence.isEmpty {
                results.append(SentenceResult(sentence: sentence, score: score))
            }
            return true
        }

        return results
    }

    // MARK: - Formatting

    private func sentimentLabel(_ score: Double) -> String {
        switch score {
        case 0.5...:  return "positive"
        case 0.1..<0.5: return "slightly positive"
        case -0.1..<0.1: return "neutral"
        case -0.5..<(-0.1): return "slightly negative"
        default: return "negative"
        }
    }

    private func sentimentIcon(_ score: Double) -> String {
        switch score {
        case 0.5...:  return "😊"
        case 0.1..<0.5: return "🙂"
        case -0.1..<0.1: return "😐"
        case -0.5..<(-0.1): return "🙁"
        default: return "😠"
        }
    }
}

// MARK: - Models

struct SentimentResult: Codable {
    let score: Double
    let label: String
}

struct SentenceResult: Codable {
    let sentence: String
    let score: Double
}
