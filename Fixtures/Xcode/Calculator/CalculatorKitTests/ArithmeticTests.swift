import XCTest
@testable import CalculatorKit

final class ArithmeticTests: XCTestCase {
    func testAdd() {
        XCTAssertEqual(Arithmetic.add(2, 3), 5)
    }

    func testSubtract() {
        XCTAssertEqual(Arithmetic.subtract(5, 3), 2)
    }

#if FIXTURE_FAIL
    func testFixtureFailure() {
        XCTAssertEqual(Arithmetic.add(2, 2), 5, "fixture failure")
    }
#endif
}
