import ArgumentParser
import AIHelpers
import Foundation

@main
struct Qa: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "qa",
        abstract: "Answer a question about the passed text using on-device Apple Intelligence.",
        discussion: """
        Answers a question about the input text using Apple's on-device \
        foundation model.

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Question to answer about the text.")
    var question: String

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a helpful assistant that answers questions about the text \
        the user provides. Be direct and accurate. Only use information from the \
        provided text; if the answer is not there, say so.
        """

        let prompt = """
        Question:
        \(question)

        Text:
        ---
        \(text)
        ---
        """

        let answer = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt
        )

        let answerText = answer.trimmingCharacters(in: .whitespacesAndNewlines)

        try Output.emit(
            AnswerResult(
                question: question,
                answer: answerText,
                inputLength: text.count
            ),
            asJSON: options.json,
            text: answerText
        )
    }
}

// MARK: - Models

struct AnswerResult: Codable {
    let question: String
    let answer: String
    let inputLength: Int
}
