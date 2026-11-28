#if os(macOS)
import Foundation
import XCTest
@testable import CodeCoverage

final class DoubleRoundToDecimalTests: XCTestCase {
    // MARK: - Tests

    func test_roundToDecimal_default_is_two_fraction_digits() {
        XCTAssertEqual(76.555.roundToDecimal(), 76.56)
    }

    func test_roundToDecimal_zero_fraction_digits() {
        XCTAssertEqual(12.7.roundToDecimal(0), 13.0)
    }

    func test_roundToDecimal_handles_zero() {
        XCTAssertEqual(0.0.roundToDecimal(), 0.0)
    }

    func test_roundToDecimal_handles_negative_value() {
        XCTAssertEqual((-76.555).roundToDecimal(), -76.56)
    }
}
#endif
