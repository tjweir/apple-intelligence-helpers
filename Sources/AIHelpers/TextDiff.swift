import Foundation

/// Word-level comparison shared by the CLI tools, so every tool reports the
/// same segments for the same input.
public enum TextDiff {

    /// One run of words that appears in both texts (`.same`), only in the
    /// first (`.deleted`), or only in the second (`.inserted`).
    public struct Change: Codable, Equatable {
        public enum Kind: String, Codable { case same, deleted, inserted }

        public let kind: Kind
        public let text: String
    }

    /// Differences between two texts, reported as whole-word segments.
    public static func compare(_ first: String, _ second: String) -> [Change] {
        let a = tokenize(first)
        let b = tokenize(second)

        let table = Self.lcsTable(a, b)

        // Backtrack through the table to recover the alignment.
        var i = 0, j = 0, result: [Change] = []

        while i < a.count && j < b.count {
            if a[i] == b[j] {
                result.append(.init(kind: .same, text: a[i]))
                i += 1
                j += 1
            } else if table[i + 1][j] >= table[i][j + 1] {
                result.append(.init(kind: .deleted, text: a[i]))
                i += 1
            } else {
                result.append(.init(kind: .inserted, text: b[j]))
                j += 1
            }
        }

        while i < a.count { result.append(.init(kind: .deleted, text: a[i])); i += 1 }
        while j < b.count { result.append(.init(kind: .inserted, text: b[j])); j += 1 }

        return merge(result)
    }

    /// Adjacent segments of the same kind are joined into one, so the
    /// output has one entry per contiguous run rather than per word.
    private static func merge(_ changes: [Change]) -> [Change] {
        var merged: [Change] = []
        for change in changes {
            if var last = merged.last, last.kind == change.kind {
                merged[merged.count - 1] = Change(kind: change.kind, text: last.text + " " + change.text)
            } else {
                merged.append(change)
            }
        }
        return merged
    }

    /// Split into lowercased word tokens by punctuation and whitespace.
    private static func tokenize(_ text: String) -> [String] {
        text.lowercased()
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }

    /// Longest-common-subsequence lengths for every suffix pair, as a
    /// (count + 1) × (count + 1) table.
    private static func lcsTable(_ a: [String], _ b: [String]) -> [[Int]] {
        var table = [[Int]](repeating: [Int](repeating: 0, count: b.count + 1), count: a.count + 1)

        for i in stride(from: a.count - 1, through: 0, by: -1) {
            for j in stride(from: b.count - 1, through: 0, by: -1) {
                table[i][j] = a[i] == b[j]
                    ? 1 + table[i + 1][j + 1]
                    : max(table[i + 1][j], table[i][j + 1])
            }
        }

        return table
    }
}