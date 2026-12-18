import ArgumentParser
import AIHelpers
import Foundation

@main
struct Diff: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "diff",
        abstract: "Compare two texts and show the differences.",
        discussion: """
        Compares two pieces of text word by word, highlighting the parts that \
        differ, and reports how much of the text changed.

        Provide two file paths, or pipe one text via stdin and pass the other as a file.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Ignore case when comparing.")
    var ignoreCase = false

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let (textA, textB) = try Self.resolveTexts(options.file, options.file2)

        let segments = TextDiff.compare(textA, textB)

        if options.json {
            try Output.json(DiffResult(
                segments: segments.map { Segment(kind: $0.kind.rawValue, text: $0.text) },
                similarity: Self.similarity(segments)
            ))
        } else {
            Self.printSegmented(segments)
        }
    }

    /// Resolves the two texts to compare, following the same convention as
    /// the other comparison tools: both sides are a file path when given; a
    /// missing side is read from stdin.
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

    /// The inline-markup view: the text with the changed words marked.
    private static func printSegmented(_ segments: [TextDiff.Change]) {
        var line = ""
        for segment in segments {
            switch segment.kind {
            case .same:
                line += segment.text
            case .deleted:
                line += "[-\(segment.text)-]"
            case .inserted:
                line += "{+\(segment.text)+}"
            }
        }

        Output.text(line)

        let removed = segments.filter { $0.kind == .deleted }.count
        let inserted = segments.filter { $0.kind == .inserted }.count
        let changed = removed + inserted

        Output.text("\(changed) change\(changed == 1 ? "" : "s"): \(removed) deletion\(removed == 1 ? "" : "s"), \(inserted) insertion\(inserted == 1 ? "" : "s").")
    }

    /// Fraction of segments that are unchanged, on a 0...1 scale.
    private static func similarity(_ segments: [TextDiff.Change]) -> Double {
        let total = segments.map(\.text.count).reduce(0, +)
        guard total > 0 else { return 0 }

        let unchanged = segments
            .filter { $0.kind == .same }
            .map(\.text.count)
            .reduce(0, +)
        return Double(unchanged) / Double(total)
    }
}

// MARK: - Models

/// One segment of the comparison, as encoded under `--json`.
struct Segment: Codable {
    let kind: String
    let text: String
}

/// The command's result, as pretty-printed under `--json`.
struct DiffResult: Codable {
    let segments: [Segment]
    let similarity: Double
}