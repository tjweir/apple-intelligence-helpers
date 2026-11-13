import ArgumentParser
import AIHelpers
import NaturalLanguage
import Foundation

@main
struct LangID: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Identify the language of text.",
        discussion: """
        Uses Apple's NaturalLanguage framework to detect the dominant language \
        and optionally list alternative hypotheses with confidence scores.

        Reads from a file or stdin.
        """
    )

    @Argument(help: "Path to a text file. Omit to read from stdin.")
    var file: String?

    @Flag(name: .long, help: "Output as JSON.")
    var json = false

    @Option(name: .long, help: "Max number of language hypotheses to return.")
    var topK: Int = 1

    mutating func run() throws {
        let text = try TextInput.read(from: file)

        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)

        if topK > 1 {
            let hypotheses = recognizer.languageHypotheses(withMaximum: topK)
            let results = hypotheses
                .sorted { $0.value > $1.value }
                .map { LanguageHypothesis(
                    code: $0.key.rawValue,
                    name: friendlyName(for: $0.key),
                    confidence: $0.value
                )}

            if json {
                try Output.json(results)
            } else {
                for h in results {
                    print("\(h.name) (\(h.code)): \(String(format: "%.1f%%", h.confidence * 100))")
                }
            }
        } else {
            guard let lang = recognizer.dominantLanguage else {
                print("unknown")
                return
            }
            let result = LanguageResult(
                code: lang.rawValue,
                name: friendlyName(for: lang)
            )
            if json {
                try Output.json(result)
            } else {
                print("\(result.name) (\(result.code))")
            }
        }
    }

    private func friendlyName(for language: NLLanguage) -> String {
        let locale = Locale.current
        return locale.localizedString(forLanguageCode: language.rawValue)
            ?? language.rawValue
    }
}

// MARK: - Models

struct LanguageResult: Codable {
    let code: String
    let name: String
}

struct LanguageHypothesis: Codable {
    let code: String
    let name: String
    let confidence: Double
}
