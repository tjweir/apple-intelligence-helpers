import ArgumentParser
import AIHelpers
import Foundation

@main
struct Transliterate: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Transliterate text between writing systems.",
        discussion: """
        Converts text from one script to another using on-device string \
        transforms, or strips diacritics to produce ASCII-only text.

        Reads from a file or stdin.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Transform to apply, e.g. cyrillic-latin, greek-latin, hangul-latin, or latin-ascii (default).")
    var transform: String = "latin-ascii"

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        guard Transliteration.isSupported(transform) else {
            throw ValidationError("Unsupported transform: '\(transform)'. Try 'latin-ascii', 'cyrillic-latin', or 'greek-latin'.")
        }

        let text = try TextInput.read(from: options.file)
        let converted = Transliteration.transform(text, transform)

        if options.json {
            try Output.json(TransliterationResult(
                original: text,
                transform: transform,
                converted: converted
            ))
        } else {
            Output.text(converted)
        }
    }
}

// MARK: - Models

struct TransliterationResult: Codable {
    let original: String
    let transform: String
    let converted: String
}