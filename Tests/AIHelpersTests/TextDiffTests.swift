import XCTest
@testable import AIHelpers

/// Word-level diffing shared by the CLI tools.
final class TextDiffTests: XCTestCase {
    // MARK: - Identical and near-identical inputs

    func testIdenticalTextsProduceASingleSameRun() {
        XCTAssertEqual(TextDiff.compare("one two three", "one two three"),
                       [TextDiff.Change(kind: .same, text: "one two three")])
    }

    func testOneWordSubstitutionIsADeletionAndAnInsertion() {
        XCTAssertEqual(TextDiff.compare("the quick brown fox", "the quick brown dog"), [
            TextDiff.Change(kind: .same, text: "the quick brown"),
            TextDiff.Change(kind: .deleted, text: "fox"),
            TextDiff.Change(kind: .inserted, text: "dog"),
        ])
    }

    func testMiddleWordDeletion() {
        XCTAssertEqual(TextDiff.compare("one two three", "one three"), [
            TextDiff.Change(kind: .same, text: "one"),
            TextDiff.Change(kind: .deleted, text: "two"),
            TextDiff.Change(kind: .same, text: "three"),
        ])
    }

    func testInsertionAtStart() {
        XCTAssertEqual(TextDiff.compare("two three", "one two three"), [
            TextDiff.Change(kind: .inserted, text: "one"),
            TextDiff.Change(kind: .same, text: "two three"),
        ])
    }

    // MARK: - Structural cases

    func testCompletelyDifferentTextsProduceOneDeletionAndOneInsertion() {
        // No shared words: the whole texts are deleted and re-inserted.
        XCTAssertEqual(TextDiff.compare("one two", "three four"), [
            TextDiff.Change(kind: .deleted, text: "one two"),
            TextDiff.Change(kind: .inserted, text: "three four"),
        ])
    }

    func testEmptyTextsProduceNoChanges() {
        XCTAssertTrue(TextDiff.compare("", "").isEmpty)
    }

    func testDeletionOfEverything() {
        XCTAssertEqual(TextDiff.compare("one two", ""), [
            TextDiff.Change(kind: .deleted, text: "one two")
        ])
    }

    func testInsertionIntoEmptyText() {
        XCTAssertEqual(TextDiff.compare("", "one two"), [
            TextDiff.Change(kind: .inserted, text: "one two")
        ])
    }

    // MARK: - Normalization

    func testCaseIsNormalizedBeforeComparing() {
        // "Hello" and "hello" compare as the same token.
        XCTAssertEqual(TextDiff.compare("Hello World", "hello world"),
                       [TextDiff.Change(kind: .same, text: "hello world")])
    }

    func testPunctuationSplitsWordsBeforeComparing() {
        // Punctuation is not part of a token, so "cat,dog" and "cat dog"
        // produce the same sequence of words.
        XCTAssertEqual(TextDiff.compare("cat,dog", "cat dog"),
                       [TextDiff.Change(kind: .same, text: "cat dog")])
    }
}