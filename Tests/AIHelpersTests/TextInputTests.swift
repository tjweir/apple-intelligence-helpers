import XCTest
@testable import AIHelpers

/// Input handling: read text from a file argument (or stdin when no file given).
final class TextInputTests: XCTestCase {
    /// Runs `body` with a temporary file containing `contents`, then cleans up.
    private func withTempFile(_ contents: String,
                              _ body: (String) throws -> Void) throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("aihelpers-test-\(UUID().uuidString).txt")
        try contents.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        try body(url.path)
    }

    // MARK: - Reading

    func testReadReturnsTheFileContents() throws {
        try withTempFile("Hello, world!") { path in
            XCTAssertEqual(try TextInput.read(from: path), "Hello, world!")
        }
    }

    func testReadPreservesUnicode() throws {
        try withTempFile("Héllo — 你好 🎉") { path in
            XCTAssertEqual(try TextInput.read(from: path), "Héllo — 你好 🎉")
        }
    }

    func testReadPreservesNewlines() throws {
        try withTempFile("line one\nline two\n") { path in
            XCTAssertEqual(try TextInput.read(from: path), "line one\nline two\n")
        }
    }

    func testReadPreservesLeadingAndTrailingWhitespace() throws {
        try withTempFile("  spaced  ") { path in
            XCTAssertEqual(try TextInput.read(from: path), "  spaced  ")
        }
    }

    // MARK: - Edge cases

    func testReadOfAnEmptyFileReturnsAnEmptyString() throws {
        try withTempFile("") { path in
            XCTAssertEqual(try TextInput.read(from: path), "")
        }
    }

    func testReadOfAWhitespaceOnlyFileReturnsOnlyWhitespace() throws {
        try withTempFile("   \n  ") { path in
            XCTAssertEqual(try TextInput.read(from: path), "   \n  ")
        }
    }

    func testReadOfANonexistentFileThrows() {
        let missing = "/definitely/does/not/exist/\(UUID().uuidString).txt"
        XCTAssertThrowsError(try TextInput.read(from: missing))
    }

    func testReadOfADirectoryThrows() {
        let dir = FileManager.default.temporaryDirectory.path
        XCTAssertThrowsError(try TextInput.read(from: dir))
    }
}
