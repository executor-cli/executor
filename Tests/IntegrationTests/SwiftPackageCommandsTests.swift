import Foundation
import Testing

/// `executor swift build|test` on `Fixtures/SPM/Calculator` (macOS and Linux).
@Suite(.enabled(if: Integration.isEnabled), .serialized)
struct SwiftPackageCommandsTests {
    @Test
    func buildSucceeds() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "build"])
        #expect(result.status == 0, "\(result.output)")
    }

    @Test
    func buildErrorFails() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "build", "-Xswiftc", "-DFIXTURE_BUILD_ERROR"])
        #expect(result.status != 0)
        #expect(fixture.contents("app.log").contains("[swift-package] Failed build"))
        #expect(!fixture.fileExists("app-swift-build.log"))
        #expect(
            result.output.contains("cannot convert value of type 'String' to specified type 'Int'"),
            "\(result.output)"
        )
    }

    @Test
    func buildWarningSucceedsAndIsReported() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "build", "-Xswiftc", "-DFIXTURE_WARNING"])
        #expect(result.status == 0, "\(result.output)")
        #expect(result.output.contains("fixture warning"), "\(result.output)")
    }

    @Test
    func succeedsAndWritesLog() throws {
        let fixture = try Fixture("SPM/Calculator")
        let logs = fixture.url("logs")
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        let result = try fixture.executor(["swift", "test", "--creation-logs-path", logs.path])
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.fileExists("logs/log.log"))
    }

    @Test
    func failingTestFails() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "test", "-Xswiftc", "-DFIXTURE_FAIL"])
        #expect(result.status != 0)
        #expect(result.output.contains("fixture failure"), "\(result.output)")

        try FileManager.default.createDirectory(at: fixture.url("reports"), withIntermediateDirectories: true)
        let report = try fixture.executor(
            ["test", "report", "--report-for-type", "swift", ".", "--output-path", "reports"]
        )
        #expect(report.status == 0, "\(report.output)")
        let junit = fixture.contents("reports/junit.xml")
        #expect(junit.contains(#"tests="5" failures="2""#), "\(junit)")
        #expect(junit.contains("fixture failure"), "\(junit)")
    }

    @Test
    func customTestLogIsUsedAlongsideAppDiagnostics() throws {
        let fixture = try Fixture("SPM/Calculator")
        try "Test Case 'Calculator.testAdd' passed (0.001 seconds)".write(
            to: fixture.url("custom.log"), atomically: true, encoding: .utf8
        )
        try "[swift-package] Finished test".write(
            to: fixture.url("app.log"), atomically: true, encoding: .utf8
        )

        let result = try fixture.executor(["test", "report", "--report-for-type", "swift", "."])
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.contents("junit.xml").contains("testAdd"))
    }

    @Test
    func filterIsPassedThrough() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor([
            "swift",
            "test",
            "-Xswiftc",
            "-DFIXTURE_FAIL",
            "--filter",
            "testAdd"
        ])
        #expect(result.status == 0, "\(result.output)")
    }

    /// One `swift test --enable-code-coverage` run feeds `coverage swift` and `test report`.
    @Test
    func coverageAndTestReportAfterTests() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "test", "--enable-code-coverage"])
        #expect(result.status == 0, "\(result.output)")
        #expect(!fixture.files(under: ".build", endingWith: "codecov/Calculator.json").isEmpty)

        // multiply() and reset() are untested on purpose: the value only changes with the fixture code.
        let coverage = try fixture.executor(["coverage", "swift"])
        #expect(coverage.status == 0, "\(coverage.output)")
        #expect(coverage.output.contains("Test Coverage: 66.67%"), "\(coverage.output)")

#if os(macOS)
        // llvm-cov (through xcrun) counts lines of the test binaries only, hence a different value.
        let llvmCoverage = try fixture.executor(["coverage", "swift", "--type", "llvm-cov"])
        #expect(llvmCoverage.status == 0, "\(llvmCoverage.output)")
        #expect(llvmCoverage.output.contains("Test Coverage: 71.43%"), "\(llvmCoverage.output)")
#endif

        try FileManager.default.createDirectory(at: fixture.url("reports"), withIntermediateDirectories: true)
        let report = try fixture.executor(
            ["test", "report", "--report-for-type", "swift", ".", "--output-path", "reports"]
        )
        #expect(report.status == 0, "\(report.output)")
        #expect(fixture.fileExists("reports/junit.xml"))
        let junit = fixture.contents("reports/junit.xml")
        #expect(junit.contains(#"<testsuites id="#) && junit.contains(#"tests="3" failures="0""#), "\(junit)")
    }

    @Test
    func dependencyGraph() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["dgraph", "."])
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.contents("PackageDependencies.md").contains("```mermaid"))
    }

#if os(macOS)
    @Test
    func exportExecutableBuildsBothArchitectures() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(
            ["swift", "export", "executable", "1.0.0", "--scheme", "calc", "--export-archive-path", "export"]
        )
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.fileExists("export/exports/calc-darwin-arm64.tar.gz"))
        #expect(fixture.fileExists("export/exports/calc-darwin-amd64.tar.gz"))
    }
#endif
}
