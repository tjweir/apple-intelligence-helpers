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

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Max number of language hypotheses to return.")
    var topK: Int = 1

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let text = try TextInput.read(from: options.file)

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

            if options.json {
                try Output.json(results)
            } else {
                for h in results {
                    print("\(h.name) (\(h.code)): \(Formatting.percent(h.confidence))")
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
            if options.json {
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
