import ArgumentParser
import AIHelpers
import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

@main
struct Classify: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Classify text into one of a fixed set of labels.",
        discussion: """
        Scores how strongly a piece of text matches each label you supply, using \
        Apple's on-device foundation model.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Option(name: .long, help: "Comma-separated labels to choose from.")
    var labels: String

    @Option(name: .long, help: "Show only the highest-scoring labels.")
    var top: Int?

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    mutating func run() async throws {
        let text = try TextInput.read(from: file)
        let wanted = try Self.parseLabels(labels)

        if let top, top < 1 {
            throw ValidationError("--top must be at least 1.")
        }

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let ranked = try await Self.score(text, labels: wanted)
        let shown = top.map { Array(ranked.prefix($0)) } ?? ranked

        if json {
            try Output.json(ClassifiedLabels(labels: shown))
        } else {
            Self.printRanking(shown)
        }
    }

    // MARK: - Input

    /// Split the comma-separated label list, rejecting empties and duplicates.
    private static func parseLabels(_ raw: String) throws -> [String] {
        let listed = raw
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !listed.isEmpty else {
            throw ValidationError("Provide at least one label, e.g. --labels 'bug,question,feature'.")
        }

        var seen = Set<String>()
        for label in listed where !seen.insert(label.lowercased()).inserted {
            throw ValidationError("Duplicate label provided: '\(label)'.")
        }

        return listed
    }

    // MARK: - Generation

    /// Ask the model to score each label, then resolve the reply against the
    /// list it was given.
    ///
    /// The requested labels are authoritative: a returned label nobody asked for
    /// is dropped, and a requested label the model never scored is an error
    /// rather than a silent zero, since those are very different failures.
    @available(macOS 26, *)
    private static func score(_ text: String, labels: [String]) async throws -> [LabelScore] {
        let instructions = """
        You are a precise text classifier. Score how strongly the text matches each \
        label the user provides, returning a score for every label asked for.
        """

        let prompt = """
        \(instructions)

        Labels:
        \(labels.joined(separator: ", "))

        Text:
        ---
        \(text)
        ---
        """

        let reply = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt,
            as: ScoredLabels.self
        )

        var lookup: [String: Double] = [:]

        for entry in reply.labels {
            let key = entry.label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard lookup[key] == nil else {
                throw ValidationError("The model returned two scores for '\(entry.label)'.")
            }
            lookup[key] = min(max(entry.confidence, 0), 1)
        }

        let missing = labels.filter { lookup[$0.lowercased()] == nil }
        guard missing.isEmpty else {
            throw ValidationError(
                "The model did not return a score for: \(missing.joined(separator: ", "))."
            )
        }

        return labels.compactMap { label in
            guard let confidence = lookup[label.lowercased()] else { return nil }
            return LabelScore(label: label, confidence: confidence)
        }
        .sorted { $0.confidence > $1.confidence }
    }

    // MARK: - Output

    private static func printRanking(_ ranked: [LabelScore]) {
        guard !ranked.isEmpty else {
            Output.text("No labels were scored.")
            return
        }

        let column = ranked.map { $0.label.count }.max() ?? 0

        for entry in ranked {
            // Bars show absolute confidence, so a 50% score is always half a bar
            // no matter how the other labels scored.
            let bar = String(repeating: "█", count: Int((entry.confidence * 20).rounded()))
            let score = String(format: "%.1f%%", entry.confidence * 100)
            let label = entry.label.padding(toLength: column, withPad: " ", startingAt: 0)
            Output.text("\(bar)  \(label)  \(score)")
        }
    }
}

// MARK: - Output types

/// One label and how confidently it applies to the text.
struct LabelScore: Codable {
    let label: String
    let confidence: Double
}

/// The command's result, as pretty-printed under `--json`.
struct ClassifiedLabels: Codable {
    let labels: [LabelScore]
}

// MARK: - Model request types

/// The structured reply the model is asked for.
@available(macOS 26, *)
@Generable
struct ModelLabelScore {
    @Guide(description: "The label, spelled exactly as the user provided it.")
    var label: String

    @Guide(description: "How confidently this label applies to the text, from 0 to 1.")
    var confidence: Double
}

/// A full scoring of every label the user asked about.
@available(macOS 26, *)
@Generable
struct ScoredLabels {
    @Guide(description: "A score for every label the user provided, and nothing else.")
    var labels: [ModelLabelScore]
}
