import ArgumentParser
import AIHelpers
import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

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
        You are a meticulous proofreader. Identify each issue in the text and \
        propose a concrete fix for it.
        """

        let prompt = """
        Review the following text and list any issues:
        ---
        \(text)
        ---
        """

        let reply = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt,
            as: SuggestionList.self
        )

        let items = reply.suggestions

        if json {
            try Output.json(SuggestionsResult(
                suggestions: items.map { SuggestionItem(issue: $0.issue, suggestion: $0.suggestion) }
            ))
        } else {
            if items.isEmpty {
                Output.text("No issues found.")
            } else {
                for item in items {
                    Output.text("\(item.issue) → \(item.suggestion)")
                }
            }
        }
    }
}

// MARK: - Models

struct ProofreadResult: Codable {
    let corrected: String
    let hadChanges: Bool
}

struct SuggestionItem: Codable {
    let issue: String
    let suggestion: String
}

struct SuggestionsResult: Codable {
    let suggestions: [SuggestionItem]
}

// MARK: - Model request types

/// One suggested correction.
@available(macOS 26, *)
@Generable
struct ModelSuggestion {
    @Guide(description: "The issue found in the text, described briefly.")
    var issue: String

    @Guide(description: "How to fix the issue.")
    var suggestion: String
}

/// The structured reply the model is asked for.
@available(macOS 26, *)
@Generable
struct SuggestionList {
    @Guide(description: "The issues found in the text, most important first.")
    var suggestions: [ModelSuggestion]
}
