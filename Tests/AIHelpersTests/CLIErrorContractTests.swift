import XCTest
@testable import AIHelpers

/// The uniform error contract: every failure is reshaped into one format,
/// regardless of which option was wrong or which stage failed.
final class CLIErrorContractTests: XCTestCase {
    // A command with an Int option (to exercise invalid-value errors) and a flag.
    private struct OptionsFixture: ParsableCommand {
        @Option(name: .long)
        var level: Int = 1

        @Flag(name: .long)
        var loud = false

        mutating func run() throws {}
    }

    // A command with a required option (to exercise missing-required errors).
    private struct RequiredFixture: ParsableCommand {
        @Option(name: .long)
        var domain: String // required, no default

        mutating func run() throws {}
    }

    /// Captures the error thrown by parsing, or nil if parsing succeeded.
    private func captureError(_ body: () throws -> Void) -> (any Error)? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// Every failure renders as: an "Error: " line, the usage for the command
    /// that failed, and a pointer to the full help.
    private func assertUniform(_ text: String,
                               file: StaticString = #filePath,
                               line: UInt = #line) {
        XCTAssertTrue(text.hasPrefix("Error: "),
                      "error text must start with 'Error: ' — got: \(text)",
                      file: file, line: line)
        XCTAssertTrue(text.hasSuffix("See '--help' for more information."),
                      "error text must end with a help pointer — got: \(text)",
                      file: file, line: line)
    }

    // MARK: - Unknown option

    func testUnknownOptionProducesUniformError() throws {
        let error = try XCTUnwrap(captureError { _ = try OptionsFixture.parse(["--bogus"]) },
                                   "expected an unknown-option error")
        let text = CLI.errorText(error, for: OptionsFixture.self)
        assertUniform(text)
        XCTAssertTrue(text.contains("--bogus"), "error should mention the unknown option")
    }

    // MARK: - Invalid value

    func testInvalidValueProducesUniformError() throws {
        let error = try XCTUnwrap(captureError { _ = try OptionsFixture.parse(["--level", "notanint"]) },
                                   "expected an invalid-value error")
        let text = CLI.errorText(error, for: OptionsFixture.self)
        assertUniform(text)
    }

    // MARK: - Missing required option

    func testMissingRequiredOptionProducesUniformError() throws {
        let error = try XCTUnwrap(captureError { _ = try RequiredFixture.parse([]) },
                                   "expected a missing-required error")
        let text = CLI.errorText(error, for: RequiredFixture.self)
        assertUniform(text)
    }

    // MARK: - The usage is always included

    func testErrorTextAlwaysIncludesTheUsage() throws {
        let error = try XCTUnwrap(captureError { _ = try OptionsFixture.parse(["--bogus"]) },
                                   "expected an unknown-option error")
        let text = CLI.errorText(error, for: OptionsFixture.self)
        let usage = OptionsFixture.usageString()
        XCTAssertFalse(usage.isEmpty, "fixture should have a usage string")
        XCTAssertTrue(text.contains(usage), "error text should include the usage")
    }

    // MARK: - CommonOptions parsing

    func testCommonOptionsParsesFileAndJSONFlag() throws {
        let options = try CommonOptions.parse(["docs/readme.txt", "--json"])
        XCTAssertEqual(options.file, "docs/readme.txt")
        XCTAssertTrue(options.json)
    }

    func testCommonOptionsDefaultsToStdinAndText() throws {
        let options = try CommonOptions.parse([])
        XCTAssertNil(options.file)
        XCTAssertFalse(options.json)
    }

    func testCommonOptionsParsesJSONFlagAlone() throws {
        let options = try CommonOptions.parse(["--json"])
        XCTAssertNil(options.file)
        XCTAssertTrue(options.json)
    }
}
