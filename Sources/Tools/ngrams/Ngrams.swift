import ArgumentParser
import AIHelpers
import Foundation

@main
struct Ngrams: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ngrams",
        abstract: "Count repeated word sequences in a text.",
        discussion: """
        Builds a frequency table of the word n-grams in the input — the sequences \
        of one or more consecutive words — and prints the most common ones first.

        Reads from a file or stdin.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Length of each n-gram.")
    var n: Int = 2

    @Option(name: .long, help: "Number of top n-grams to show.")
    var top: Int = 10

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        guard n >= 1 else {
            throw ValidationError("--n must be at least 1.")
        }
        guard top >= 1 else {
            throw ValidationError("--top must be at least 1.")
        }

        let text = try TextInput.read(from: options.file)

        var frequencies = TextAnalysis.ngrams(text, n: n)

        let ranked = Array(frequencies.sorted {
            $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value
        }.prefix(top).map { Ngram(word: $0.key, count: $0.value) })

        if options.json {
            try Output.json(NgramResult(n: n, top: ranked, distinct: frequencies.count))
        } else {
            Self.printTable(ranked)
        }
    }

    /// Plain-text output: an aligned table, counts on the right.
    private static func printTable(_ rows: [Ngram]) {
        guard !rows.isEmpty else {
            Output.text("No repeated word sequences to show.")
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
struct Ngram: Codable {
    let word: String
    let count: Int
}

/// The command's result, as pretty-printed under `--json`.
struct NgramResult: Codable {
    let n: Int
    let top: [Ngram]
    let distinct: Int
}