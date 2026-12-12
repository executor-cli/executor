import Foundation
import Testing

@Suite(.enabled(if: Integration.isEnabled))
struct ReportLoggingTests {
    @Test
    func coverageKeepsTheResultSeparateFromVerboseDiagnostics() throws {
        let fixture = try Fixture("SPM/Calculator")
        let folder = fixture.url(".build/debug/codecov")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try #"{"data":[]}"#.write(
            to: folder.appendingPathComponent("private-token.json"), atomically: true, encoding: .utf8
        )

        let result = try fixture.executor(["coverage", "swift"])
        #expect(result.status == 0)
        #expect(result.output.trimmingCharacters(in: .whitespacesAndNewlines) == "Test Coverage: 0.00%")

        let verbose = try fixture.executor(["coverage", "swift", "--verbose"])
        #expect(verbose.output.contains("[coverage] Reading Codecov data"))
        #expect(verbose.output.contains("[coverage] Coverage complete"))
        #expect(!verbose.output.contains("private-token"))
        #expect(!fixture.contents("app.log").contains("private-token"))
    }

    @Test
    func missingCoverageInputsNameTheStepWithoutPrintingArguments() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor([
            "coverage",
            "swift",
            "--derived-data",
            "private-token",
            "--verbose"
        ])
        #expect(result.status != 0)
        #expect(result.output.contains("[coverage] Finding Codecov report failed"))
        #expect(!result.output.contains("private-token"))
        #expect(!fixture.contents("app.log").contains("private-token"))
    }

    @Test
    func reportIgnoresTheDiagnosticLogAndDoesNotEchoInput() throws {
        let fixture = try Fixture("SPM/Calculator")
        let file = fixture.url("private-token.log")
        let args = ["test", "report", "--report-for-type", "swift", ".", "--verbose"]
        try "private-token".write(to: file, atomically: true, encoding: .utf8)
        let failure = try fixture.executor(args)
        #expect(failure.status != 0)
        #expect(failure.output.contains("[test-report] Generating Swift JUnit report failed"))
        #expect(!failure.output.contains("private-token"))

        try "Test Case 'Calculator.testAdd' passed (0.001 seconds)".write(
            to: file, atomically: true, encoding: .utf8
        )
        let success = try fixture.executor(args)
        #expect(success.status == 0)
        #expect(success.output.contains("[test-report] Report complete"))
        #expect(fixture.contents("junit.xml").contains("testAdd"))
        #expect(!success.output.contains("private-token"))
        #expect(!fixture.contents("app.log").contains("private-token"))
    }
}
