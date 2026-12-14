import ArgumentParser
import AIHelpers
import NaturalLanguage
import Foundation

@main
struct Entities: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Extract named entities from text.",
        discussion: """
        Finds people, places, organizations, and other named entities using \
        Apple's NaturalLanguage framework.

        Reads from a file or stdin. Outputs as a grouped list or JSON.
        """
    )

    @OptionGroup var options: CommonOptions

    @Option(name: .long, help: "Filter to a specific entity type: person, place, organization.")
    var type: String?

    static func main() {
        CLI.main(Self.self)
    }

    mutating func run() throws {
        let text = try TextInput.read(from: options.file)
        var grouped = extractEntities(from: text)

        // Apply type filter if requested.
        if let type = type?.lowercased() {
            grouped = grouped.filter { $0.type.lowercased() == type }
        }

        if options.json {
            try Output.json(grouped)
        } else {
            for group in grouped {
                print("\(group.type):")
                for entity in group.entities {
                    print("  - \(entity)")
                }
            }
        }
    }

    // MARK: - Extraction

    private func extractEntities(from text: String) -> [EntityGroup] {
        let tagger = NLTagger(tagSchemes: [.nameType])
        tagger.string = text

        var buckets: [String: [String]] = [:]

        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .joinNames]

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .word,
            scheme: .nameType,
            options: options
        ) { tag, range in
            guard let tag else { return true }
            let entity = String(text[range])
            let typeName = friendlyName(for: tag)

            if buckets[typeName] != nil {
                if !buckets[typeName]!.contains(entity) {
                    buckets[typeName]!.append(entity)
                }
            } else {
                buckets[typeName] = [entity]
            }
            return true
        }

        // Sort groups in a predictable order.
        let order = ["person", "place", "organization"]
        return buckets
            .map { EntityGroup(type: $0.key, entities: $0.value) }
            .sorted { a, b in
                let ai = order.firstIndex(of: a.type) ?? 99
                let bi = order.firstIndex(of: b.type) ?? 99
                return ai < bi
            }
    }

    private func friendlyName(for tag: NLTag) -> String {
        switch tag {
        case .personalName: return "person"
        case .placeName: return "place"
        case .organizationName: return "organization"
        default: return tag.rawValue
        }
    }
}

// MARK: - Models

struct EntityGroup: Codable {
    let type: String
    let entities: [String]
}
