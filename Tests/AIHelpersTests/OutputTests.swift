import XCTest
@testable import AIHelpers

/// The shared JSON output pipeline: pretty-printed, sorted keys, unescaped slashes.
final class OutputTests: XCTestCase {
    // Fixtures
    private struct Payload: Codable {
        let zeta: String
        let alpha: String
    }

    private struct Link: Codable {
        let url: String
    }

    private struct Nested: Codable {
        let inner: Link
        let name: String
    }

    // MARK: - Sorted keys

    func testKeysAreSortedAlphabetically() throws {
        let json = try Output.jsonString(Payload(zeta: "z", alpha: "a"))
        let alphaRange = try XCTUnwrap(json.range(of: "\"alpha\""))
        let zetaRange = try XCTUnwrap(json.range(of: "\"zeta\""))
        XCTAssertLessThan(alphaRange.lowerBound, zetaRange.lowerBound,
                          "'alpha' should appear before 'zeta'")
    }

    // MARK: - Pretty-printed

    func testPrettyPrintedOutputIsMultiLine() throws {
        let json = try Output.jsonString(Payload(zeta: "z", alpha: "a"))
        XCTAssertTrue(json.contains("\n"), "expected pretty-printed output to contain newlines")
    }

    func testPrettyPrintedOutputIsIndented() throws {
        let json = try Output.jsonString(Payload(zeta: "z", alpha: "a"))
        // Pretty-printed JSON uses two-space indentation for keys.
        XCTAssertTrue(json.contains("\n  \"alpha\" : \"a\""),
                      "expected a two-space-indented key line, got: \(json)")
    }

    // MARK: - Unescaped slashes

    func testSlashesAreNotEscaped() throws {
        let json = try Output.jsonString(Link(url: "https://example.com/a/b"))
        // withoutEscapingSlashes: the URL appears verbatim, no "\/" escapes.
        XCTAssertTrue(json.contains("https://example.com/a/b"))
        XCTAssertFalse(json.contains("\\/"), "JSON should not contain escaped slashes")
    }

    // MARK: - Structure

    func testNestedObjectsAreEncoded() throws {
        let json = try Output.jsonString(Nested(inner: Link(url: "http://x.dev"), name: "hi"))
        XCTAssertTrue(json.contains("\"inner\" : {"))
        XCTAssertTrue(json.contains("\"url\" : \"http://x.dev\""))
    }

    // MARK: - Round-trip

    func testEncodedJSONDecodesBackToTheOriginalValue() throws {
        let original = Payload(zeta: "z", alpha: "a")
        let json = try Output.jsonString(original)
        let decoded = try JSONDecoder().decode(Payload.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.zeta, original.zeta)
        XCTAssertEqual(decoded.alpha, original.alpha)
    }

    // MARK: - Unicode

    func testUnicodeIsPreserved() throws {
        struct Name: Codable { let value: String }
        let json = try Output.jsonString(Name(value: "Héllo — 你好"))
        // JSONEncoder does not escape non-ASCII by default.
        XCTAssertTrue(json.contains("Héllo"))
        XCTAssertTrue(json.contains("你好"))
    }

    // MARK: - Numbers and booleans

    func testNumbersAndBooleansAreEncoded() throws {
        struct Value: Codable { let n: Int; let b: Bool; let d: Double }
        let json = try Output.jsonString(Value(n: 1, b: true, d: 2.5))
        XCTAssertTrue(json.contains("\"n\" : 1"))
        XCTAssertTrue(json.contains("\"b\" : true"))
        XCTAssertTrue(json.contains("\"d\" : 2.5"))
    }
}
