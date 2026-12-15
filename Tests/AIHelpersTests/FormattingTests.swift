import XCTest
@testable import AIHelpers

/// Shared output-formatting helpers used by the tools.
final class FormattingTests: XCTestCase {
    // MARK: - Percent

    func testPercentFormatsOneDecimalByDefault() {
        XCTAssertEqual(Formatting.percent(0.732), "73.2%")
    }

    func testPercentRounds() {
        // 0.6666 * 100 = 66.66 -> "66.7"
        XCTAssertEqual(Formatting.percent(0.6666), "66.7%")
    }

    func testPercentTakesCustomDecimalCount() {
        XCTAssertEqual(Formatting.percent(0.7322, decimals: 2), "73.22%")
    }

    func testPercentForWholeNumber() {
        XCTAssertEqual(Formatting.percent(0.5, decimals: 0), "50%")
    }

    func testPercentForZero() {
        XCTAssertEqual(Formatting.percent(0.0), "0.0%")
    }

    func testPercentForOne() {
        XCTAssertEqual(Formatting.percent(1.0), "100.0%")
    }

    func testPercentDoesNotClampOrWrapOutOfRangeValues() {
        // percent is a pure formatter: it does not clamp, it just scales.
        XCTAssertEqual(Formatting.percent(-0.256), "-25.6%")
    }

    // MARK: - Bar

    func testBarHalfFilled() {
        XCTAssertEqual(Formatting.bar(0.5, width: 20), "██████████░░░░░░░░░░")
    }

    func testBarEmpty() {
        XCTAssertEqual(Formatting.bar(0.0, width: 20), "░░░░░░░░░░░░░░░░░░░░")
    }

    func testBarFull() {
        XCTAssertEqual(Formatting.bar(1.0, width: 20), "████████████████████")
    }

    func testBarClampsAboveOne() {
        XCTAssertEqual(Formatting.bar(2.0, width: 20), "████████████████████")
    }

    func testBarClampsBelowZero() {
        XCTAssertEqual(Formatting.bar(-1.0, width: 20), "░░░░░░░░░░░░░░░░░░░░")
    }

    func testBarRoundsFractionalFill() {
        // 0.333 * 20 = 6.66 -> 7 filled, 13 empty
        XCTAssertEqual(Formatting.bar(0.333, width: 20), "███████░░░░░░░░░░░░░")
    }

    func testBarWithCustomCharacters() {
        XCTAssertEqual(Formatting.bar(0.5, width: 4, filled: "+", empty: "-"), "++--")
    }

    func testBarWithCustomWidth() {
        // 0.25 * 4 = 1 filled, 3 empty
        XCTAssertEqual(Formatting.bar(0.25, width: 4), "█░░░")
    }

    func testBarWithZeroWidth() {
        XCTAssertEqual(Formatting.bar(0.5, width: 0), "")
    }

    func testBarLengthIsAlwaysWidth() {
        let bar = Formatting.bar(0.37, width: 15)
        XCTAssertEqual(bar.count, 15)
    }
}
