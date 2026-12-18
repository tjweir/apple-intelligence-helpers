import ArgumentParser
import AIHelpers
import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

@main
struct ActionItems: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Pull action items and commitments out of text.",
        discussion: """
        Reads meeting notes, emails, or transcripts and lists the action items \
        they contain, using Apple's on-device foundation model. Each item is \
        paired with its owner and due date when the text names them.

        Example:
          echo "Sarah will demo the new API on Friday." | action-items

        Reads from a file or stdin. Requires macOS 26+ with Apple Intelligence enabled.
        """
    )

    @OptionGroup var options: CommonOptions

    static func main() async {
        await CLI.main(Self.self)
    }

    mutating func run() async throws {
        let text = try TextInput.read(from: options.file)

        guard #available(macOS 26, *) else {
            throw ModelError.unavailable
        }

        let instructions = """
        You are a precise assistant that identifies action items and commitments \
        in text.
        """

        let prompt = """
        \(instructions)

        Text:
        ---
        \(text)
        ---

        List every action item and commitment in the text, in the order they \
        appear. State each as a short imperative sentence (e.g. "Send the \
        draft by Friday"). Do not include actions that are already done or purely \
        informational.
        """

        let reply = try await ModelSession.generate(
            instructions: instructions,
            prompt: prompt,
            as: ModelActionList.self
        )

        let items = reply.items.map {
            ActionItem(
                task: $0.task.trimmingCharacters(in: .whitespacesAndNewlines),
                owner: $0.owner.trimmingCharacters(in: .whitespacesAndNewlines),
                due: $0.due.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }.filter { !$0.task.isEmpty }

        if options.json {
            try Output.json(ActionResult(items: items))
        } else {
            for item in items {
                Output.text(Self.render(item))
            }
        }
    }

    /// One line per item: the task, with owner and due appended when the text
    /// named them.
    private static func render(_ item: ActionItem) -> String {
        var line = "- \(item.task)"
        if !item.owner.isEmpty {
            line += " (owner: \(item.owner)"
            line += item.due.isEmpty ? ")" : ", due: \(item.due))"
        } else if !item.due.isEmpty {
            line += " (due: \(item.due))"
        }
        return line
    }
}

// MARK: - Output types

/// One action item: the task, plus who owns it and when it's due when known.
struct ActionItem: Codable {
    let task: String
    let owner: String
    let due: String
}

/// The command's result, as pretty-printed under `--json`.
struct ActionResult: Codable {
    let items: [ActionItem]
}

// MARK: - Model request types

/// The structured reply the model is asked for.
@available(macOS 26, *)
@Generable
struct ModelActionItem {
    @Guide(description: "The action, stated as a short imperative sentence.")
    var task: String

    @Guide(description: "Person responsible for this action, spelled as it appears in the text, or an empty string if no one is named.")
    var owner: String

    @Guide(description: "Due date or time reference mentioned in the text, quoted from it, or an empty string if none.")
    var due: String
}

/// The full list of action items found in the text.
@available(macOS 26, *)
@Generable
struct ModelActionList {
    @Guide(description: "Every action item and commitment in the text, in the order they appear.")
    var items: [ModelActionItem]
}