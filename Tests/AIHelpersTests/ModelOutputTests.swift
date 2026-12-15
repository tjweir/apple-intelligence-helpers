import XCTest
@testable import AIHelpers

/// Normalizing raw model text: strips echoed structural markup.
final class ModelOutputTests: XCTestCase {
    // MARK: - Recognized delimiters

    func testStripsDashes() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("---\nHello\n---"), "Hello")
    }

    func testStripsEquals() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("===\nHello\n==="), "Hello")
    }

    func testStripsAsterisks() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("***\nHello\n***"), "Hello")
    }

    func testStripsCodeFences() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("```\nHello\n```"), "Hello")
    }

    // MARK: - Interior content is preserved

    func testPreservesInteriorDelimiterLines() {
        // Only leading and trailing runs are removed; interior lines stay.
        XCTAssertEqual(ModelOutput.strippingDelimiters("A\n---\nB"), "A\n---\nB")
    }

    func testPreservesInteriorAsterisks() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("A\n***\nB"), "A\n***\nB")
    }

    // MARK: - Whitespace handling

    func testTrimsSurroundingWhitespace() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("  Hello  "), "Hello")
    }

    func testTreatsDelimitersWithSurroundingSpacesAsDelimiters() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("  ---  \nHello\n  ---  "), "Hello")
    }

    func testTreatsFencesWithSurroundingSpacesAsDelimiters() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("  ```\nHello\n```  "), "Hello")
    }

    func testStripsTrailingSpacesFromDelimiterLines() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("---   \nHello"), "Hello")
    }

    // MARK: - Edge cases

    func testReturnsEmptyStringWhenInputIsEmpty() {
        XCTAssertEqual(ModelOutput.strippingDelimiters(""), "")
    }

    func testReturnsEmptyStringWhenInputIsOnlyDelimiters() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("---\n---"), "")
    }

    func testReturnsEmptyStringWhenInputIsOnlyWhitespace() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("   \n  \n"), "")
    }

    func testPreservesUnicodeContent() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("---\nHéllo wörld\n---"), "Héllo wörld")
    }

    func testPreservesMultilineContent() {
        let result = ModelOutput.strippingDelimiters("---\nLine one\nLine two\n---")
        XCTAssertEqual(result, "Line one\nLine two")
    }

    func testMultipleDelimitersAreAllStripped() {
        XCTAssertEqual(ModelOutput.strippingDelimiters("---\n===\nHello\n===\n---"), "Hello")
    }

    func testTextThatLooksLikeADelimiterInContextIsPreserved() {
        // A line that merely contains a delimiter is not a delimiter line.
        XCTAssertEqual(ModelOutput.strippingDelimiters("See the --- separator"), "See the --- separator")
    }
}
