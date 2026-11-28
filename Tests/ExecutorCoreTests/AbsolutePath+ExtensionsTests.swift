import XCTest
@testable import ExecutorCore

final class AbsolutePathExtensionsTests: XCTestCase {
    func testConvertIntoAbsolutePathUsingDotPackageSwift() {
        // GIVEN

        let argument = "./Package.swift"

        // WHEN

        let absolutePath = AbsolutePath(argument: argument)

        // THEN

        XCTAssertNotNil(absolutePath)
    }

    func testConvertIntoAbsolutePathUsingDot() {
        // GIVEN

        let argument = "."

        // WHEN

        let absolutePath = AbsolutePath(argument: argument)

        // THEN

        XCTAssertNotNil(absolutePath)
    }

    func testConvertIntoAbsolutePathUsingEmptyArgument() {
        // GIVEN

        let argument = ""

        // WHEN

        let absolutePath = AbsolutePath(argument: argument)

        // THEN

        XCTAssertNotNil(absolutePath)
    }

    func testConvertIntoAbsolutePathUsingRootPath() {
        // GIVEN

        let argument = "/Users/Home/user"

        // WHEN

        let absolutePath = AbsolutePath(argument: argument)

        // THEN

        XCTAssertNotNil(absolutePath)
    }

    func testConvertIntoAbsoluteString() {
        // GIVEN

        let argument = "Sources"

        // WHEN

        let absolutePath = AbsolutePath(argument: argument)

        // THEN

        XCTAssertNotNil(absolutePath)
    }

    func testConvertIntoAbsoluteTestsStringFolder() {
        // GIVEN

        let argument = "Tests"

        // WHEN

        let absolutePath = AbsolutePath(argument: argument)

        // THEN

        XCTAssertNotNil(absolutePath)
    }
}
