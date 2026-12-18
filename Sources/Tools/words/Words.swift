import ArgumentParser
import AIHelpers
import Foundation

@main
struct Words: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "words",
        abstract: "Show the most frequent words in a text.",
        discussion: """
        Builds a frequency table of the distinct words in the input, with an \
        optional stopword list and a minimum word length, and prints the most \
        frequent words first.

        Reads from a file or stdin.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Number of top words to show.")
    var top: Int = 10

    @Option(name: .long, help: "Minimum word length to count.")
    var min: Int = 1

    @Flag(name: .long, help: "Include stopwords in the frequency table.")
    var all = false

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        guard top >= 1 else {
            throw ValidationError("--top must be at least 1.")
        }
        guard min >= 0 else {
            throw ValidationError("--min must be at least 0.")
        }

        let text = try TextInput.read(from: options.file)

        var frequencies = TextAnalysis.wordFrequencies(text)

        if min > 0 {
            frequencies = frequencies.filter { $0.key.count >= min }
        }

        if !all {
            frequencies = frequencies.filter { !Self.stopwords.contains($0.key) }
        }

        let ranked = Array(frequencies.sorted {
            $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value
        }.prefix(top).map { WordCount(word: $0.key, count: $0.value) })

        if options.json {
            try Output.json(WordFrequencyResult(top: ranked, distinct: frequencies.count))
        } else {
            Self.printTable(ranked)
        }
    }

    /// The most common English function words, excluded unless --all is given.
    private static let stopwords: Set<String> = [
        "a", "about", "above", "after", "again", "against", "all", "am", "an", "and",
        "any", "are", "as", "at", "be", "because", "been", "before", "being", "below",
        "between", "both", "but", "by", "can", "did", "do", "does", "doing", "down",
        "during", "each", "few", "for", "from", "further", "had", "has", "have", "having",
        "he", "her", "here", "hers", "herself", "him", "himself", "his", "how", "i", "if",
        "in", "into", "is", "it", "its", "itself", "just", "me", "more", "most", "my",
        "no", "nor", "not", "now", "of", "off", "on", "once", "only", "or", "other", "our",
        "out", "over", "own", "same", "she", "should", "so", "some", "such", "than", "that",
        "the", "their", "them", "then", "there", "these", "they", "this", "those", "through",
        "to", "too", "under", "until", "up", "very", "was", "we", "were", "what", "when",
        "where", "which", "while", "who", "whom", "why", "will", "with", "you", "your"
    ]

    /// Plain-text output: an aligned frequency table, counts on the right.
    private static func printTable(_ rows: [WordCount]) {
        guard !rows.isEmpty else {
            Output.text("No words to show.")
            return
        }

        let width = rows.map { $0.word.count }.max() ?? 0

        for row in rows {
            Output.text("\(row.word.padding(toLength: width, withPad: " ", startingAt: 0))  \(row.count)")
        }
    }
}

// MARK: - Models

/// One row of the frequency table, as encoded under `--json`.
struct WordCount: Codable {
    let word: String
    let count: Int
}

/// The command's result, as pretty-printed under `--json`.
struct WordFrequencyResult: Codable {
    let top: [WordCount]
    let distinct: Int
}