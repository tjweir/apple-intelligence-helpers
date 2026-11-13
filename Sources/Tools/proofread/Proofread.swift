import ArgumentParser
import AIHelpers
import Foundation

@main
struct Proofread: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Proofread text for grammar and style using on-device Apple Intelligence.",
        discussion: """
        Checks text for grammatical errors, awkward phrasing, and style issues. \
        Can output either the corrected text or a list of suggestions.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    @Flag(name: .long, help: "Show suggestions instead of corrected text.")
    var suggestions = false

    mutating func run() async throws {
        let text = try TextInput.read(from: file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        if suggestions {
            try await showSuggestions(for: text)
        } else {
            try await showCorrected(text)
        }
    }

    @available(macOS 26, *)
    private func showCorrected(_ text: String) async throws {
        let instructions = """
        You are a meticulous proofreader. Fix all grammatical errors, spelling \
        mistakes, and awkward phrasing. Return ONLY the corrected text with no \
        preamble, explanation, or commentary.
        """

        let prompt = """
        Proofread and correct the following text:
        ---
        \(text)
        ---
        """

        let corrected = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let result = corrected.trimmingCharacters(in: .whitespacesAndNewlines)

        if json {
            try Output.json(ProofreadResult(
                corrected: result,
                hadChanges: result != text.trimmingCharacters(in: .whitespacesAndNewlines)
            ))
        } else {
            Output.text(result)
        }
    }

    @available(macOS 26, *)
    private func showSuggestions(for text: String) async throws {
        let instructions = """
        You are a meticulous proofreader. Identify issues in the text and list \
        each one as a concrete suggestion. Format each suggestion on its own line as:
        - ISSUE: brief description → SUGGESTION: how to fix it
        If no issues are found, respond with "No issues found."
        """

        let prompt = """
        Review the following text and list any issues:
        ---
        \(text)
        ---
        """

        let response = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let result = response.trimmingCharacters(in: .whitespacesAndNewlines)

        if json {
            let items = result
                .split(separator: "\n")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            try Output.json(["suggestions": items])
        } else {
            Output.text(result)
        }
    }
}

// MARK: - Models

struct ProofreadResult: Codable {
    let corrected: String
    let hadChanges: Bool
}
