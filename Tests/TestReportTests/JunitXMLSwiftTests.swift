import Testing
@testable import TestReport

/// Shape of a `swift test` log on Swift 6.4: one XCTest run per test bundle, then Swift Testing.
private let log = """
Test Suite 'All tests' started at 2026-11-29 18:39:16.299.
Test Suite 'All tests' passed at 2026-11-29 18:39:16.300.
\t Executed 0 tests, with 0 failures (0 unexpected) in 0.000 (0.001) seconds
Test Suite 'All tests' started at 2026-11-29 18:39:16.520.
Test Suite 'CalculatorCoreTests.xctest' started at 2026-11-29 18:39:16.520.
Test Suite 'ArithmeticTests' started at 2026-11-29 18:39:16.520.
Test Case '-[CalculatorCoreTests.ArithmeticTests testAdd]' started.
Test Case '-[CalculatorCoreTests.ArithmeticTests testAdd]' passed (0.001 seconds).
Test Case '-[CalculatorCoreTests.ArithmeticTests testFixtureFailure]' started.
/tmp/ArithmeticTests.swift:15: error: -[CalculatorCoreTests.ArithmeticTests testFixtureFailure] : \
XCTAssertEqual failed: ("4") is not equal to ("5") - fixture failure
Test Case '-[CalculatorCoreTests.ArithmeticTests testFixtureFailure]' failed (0.002 seconds).
Test Suite 'ArithmeticTests' failed at 2026-11-29 18:39:16.521.
\t Executed 2 tests, with 1 failure (0 unexpected) in 0.003 (0.003) seconds
Test Suite 'CalculatorCoreTests.xctest' failed at 2026-11-29 18:39:16.521.
\t Executed 2 tests, with 1 failure (0 unexpected) in 0.003 (0.003) seconds
Test Suite 'All tests' failed at 2026-11-29 18:39:16.521.
\t Executed 2 tests, with 1 failure (0 unexpected) in 0.003 (0.003) seconds
◇ Test run started.
◇ Test addThenSubtract() started.
✔ Test addThenSubtract() passed after 0.001 seconds.
◇ Test fixtureFailure() started.
✘ Test fixtureFailure() recorded an issue at CalculatorTests.swift:15:9: Expectation failed: 1 == 2 fixture failure
✘ Test fixtureFailure() failed after 0.002 seconds with 1 issue.
✘ Test run with 2 tests in 1 suite failed after 0.002 seconds with 1 issue.
"""

struct JunitXMLSwiftTests {
    @Test
    func countsEveryXCTestRunAndSwiftTesting() throws {
        let xml = try JunitXMLSwift(input: log).xmlString
        #expect(xml.contains(#"tests="4""#), "\(xml)")
        #expect(xml.contains(#"failures="2""#), "\(xml)")
        #expect(xml.contains("testAdd"))
        #expect(xml.contains("addThenSubtract()"))
        #expect(xml.contains("fixture failure"))
    }

    @Test
    func swiftTestingFailureKeepsItsLocation() {
        let bundles = JunitXMLSwift.swiftTestingBundles(in: log)
        let failed = bundles.first?.children.first?.cases.first { $0.outcome == .failure }
        #expect(failed?.testName == "fixtureFailure()")
        #expect(failed?.failureInfo?.file == "CalculatorTests.swift")
        #expect(failed?.failureInfo?.line == 15)
    }

    /// Linux XCTest prints `Class.test` (no `-[Module.Class test]`); Testify crashed on it.
    @Test
    func parsesLinuxXCTestOutput() throws {
        let linuxLog = """
        Test Suite 'All tests' started at 2026-11-29 17:34:20.100
        Test Suite 'CalculatorPackageTests.xctest' started at 2026-11-29 17:34:20.100
        Test Suite 'ArithmeticTests' started at 2026-11-29 17:34:20.100
        Test Case 'ArithmeticTests.testAdd' started at 2026-11-29 17:34:20.100
        Test Case 'ArithmeticTests.testAdd' passed (0.001 seconds)
        Test Case 'ArithmeticTests.testFixtureFailure' started at 2026-11-29 17:34:20.101
        /tmp/ArithmeticTests.swift:15: error: ArithmeticTests.testFixtureFailure : XCTAssertEqual failed: \
        ("4") is not equal to ("5") - fixture failure
        Test Case 'ArithmeticTests.testFixtureFailure' failed (0.002 seconds)
        """
        let bundles = JunitXMLSwift.xcTestBundles(in: linuxLog)
        let cases = try #require(bundles.first?.children.first?.cases)
        #expect(cases.map(\.testName) == ["testAdd", "testFixtureFailure"])
        #expect(cases.map(\.className) == ["ArithmeticTests", "ArithmeticTests"])
        #expect(cases[1].failureInfo?.line == 15)
        #expect(cases[1].failureInfo?.reason.contains("fixture failure") == true)
    }

    @Test
    func darwinFailureIsAttachedToItsTest() throws {
        let cases = try #require(JunitXMLSwift.xcTestBundles(in: log).first?.children.first?.cases)
        let failed = try #require(cases.first { $0.outcome == .failure })
        #expect(failed.className == "ArithmeticTests")
        #expect(failed.testName == "testFixtureFailure")
        #expect(failed.failureInfo?.file == "/tmp/ArithmeticTests.swift")
    }

    @Test
    func logWithoutResultsThrows() {
        #expect(throws: (any Error).self) { try JunitXMLSwift(input: "Building for debugging...") }
    }
}
