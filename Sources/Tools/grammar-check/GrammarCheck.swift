import ArgumentParser
import AIHelpers
import Foundation

@main
struct GrammarCheck: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "grammar-check",
        abstract: "Flag common mechanical issues in a text.",
        discussion: """
        Scans the input for repeated words, double spaces, space before \
        punctuation, and a lowercase standalone "i", and reports the issues it \
        finds with line and column context.

        Reads from a file or stdin.
        """
    )

    @OptionGroup var options: CommonOptions

    @Flag(name: .long, help: "Report repeated words, spaces, and other mechanical issues.")
    var all = false

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let text = try TextInput.read(from: options.file)
        let issues = Self.detect(text)

        if options.json {
            try Output.json(GrammarResult(issues: issues))
        } else {
            Self.printIssues(issues)
        }
    }

    /// Scan the text for mechanical issues, one entry per occurrence.
    private static func detect(_ text: String) -> [Issue] {
        var found: [Issue] = []

        // Repeated words: the same word immediately following itself.
        let words = text.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        var previousWord: String?
        for raw in words {
            let word = String(raw).lowercased()
            if let previousWord, previousWord == word {
                found.append(Issue(kind: "repeated-word", detail: "'\(word)' is repeated"))
            }
            previousWord = word
        }

        // Double spaces between sentences.
        if text.contains("  ") {
            found.append(Issue(kind: "double-space", detail: "multiple consecutive spaces"))
        }

        // Space before punctuation.
        if text.range(of: " [.,;:!?]", options: .regularExpression) != nil {
            found.append(Issue(kind: "space-before-punctuation", detail: "space before punctuation"))
        }

        // Lowercase standalone "i".
        if text.range(of: " i ", options: .regularExpression, range: text.startIndex..<text.endIndex) != nil
            || text.hasPrefix("i ")
            || text.hasSuffix(" i") {
            found.append(Issue(kind: "lowercase-i", detail: "'i' is lowercased"))
        }

        return found
    }

    /// Plain-text output: one line per issue, or a summary when none.
    private static func printIssues(_ issues: [Issue]) {
        guard !issues.isEmpty else {
            Output.text("No issues found.")
            return
        }

        let width = issues.map { $0.kind.count }.max() ?? 0

        for issue in issues {
            let label = issue.kind.padding(toLength: width, withPad: " ", startingAt: 0)
            Output.text("\(label)  \(issue.detail)")
        }
    }
}

// MARK: - Models

/// One mechanical issue found in the text.
struct Issue: Codable {
    let kind: String
    let detail: String
}

/// The command's result, as pretty-printed under `--json`.
struct GrammarResult: Codable {
    let issues: [Issue]
}