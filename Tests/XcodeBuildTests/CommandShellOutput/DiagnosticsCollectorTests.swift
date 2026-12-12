import ExecutorCore
import Foundation
import Testing
@testable import XcodeBuild

/// Logs recorded from `xcodebuild` on `Fixtures/Xcode/Calculator` (paths replaced by `/project`).
func recordedXcodebuildLog(_ name: String) throws -> [String] {
    let url = try #require(Bundle.module.url(forResource: "XcodebuildLogs/\(name)", withExtension: "log"))
    return try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
}

struct DiagnosticsCollectorTests {
    private func collect(_ lines: [String]) -> DiagnosticsCollector {
        let collector = DiagnosticsCollector()
        collector.handle(lines: lines, from: .standardOutput)
        return collector
    }

    @Test
    func buildErrorLogHasOneErrorAndOneWarning() throws {
        let collector = try collect(recordedXcodebuildLog("build-error"))

        #expect(collector.result == "BUILD FAILED")
        #expect(collector.count(of: .error) == 1, "\(collector.diagnostics)")
        #expect(collector.count(of: .warning) == 1, "\(collector.diagnostics)")
        let error = try #require(collector.diagnostics.first { $0.kind == .error })
        #expect(error.message == "cannot convert value of type 'String' to specified type 'Int'")
        #expect(error.location == "/project/CalculatorKit/Arithmetic.swift:21:30")
    }

    @Test
    func failureLogHasBothTestFailures() throws {
        let collector = try collect(recordedXcodebuildLog("test-failure"))

        #expect(collector.result == "TEST FAILED")
        let failures = collector.diagnostics.filter { $0.kind == .testFailure }
        #expect(failures.map(\.test) == [
            "-[CalculatorKitTests.ArithmeticTests testFixtureFailure]",
            "fixtureFailure()"
        ])
        #expect(failures[0].message.contains("fixture failure"))
        #expect(failures[1].location == "CalculatorTests.swift:16:9")
        #expect(collector.count(of: .error) == 0, "\(collector.diagnostics)")
    }

    @Test(arguments: [
        "   |          `- warning: fixture warning",
        "2026-11-29 19:54:54.624 appintentsmetadataprocessor[58132:2051320] warning: Metadata extraction skipped.",
        "SwiftCompile normal arm64 Compiling\\ Arithmetic.swift /project/Arithmetic.swift",
        ""
    ])
    func linesThatAreNotDiagnostics(line: String) {
        #expect(XcodeBuildDiagnostic.parse(line) == nil)
    }

    @Test
    func linuxXCTestFailureAndToolError() throws {
        let test = try #require(
            XcodeBuildDiagnostic
                .parse("/project/Tests/ArithmeticTests.swift:15: error: ArithmeticTests.testX : boom")
        )
        #expect(test.kind == .testFailure)
        #expect(test.test == "ArithmeticTests.testX")

        let tool = try #require(XcodeBuildDiagnostic.parse("xcodebuild: error: Unable to find a destination"))
        #expect(tool.kind == .error)
        #expect(tool.file == nil)
    }
}

struct RawLogSinkTests {
    @Test
    func replacedByTheFirstRunAppendedByTheNextOnes() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "raw-log-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let path = try AbsolutePath(validating: directory.appending(path: "nested/xcodebuild.log").path)

        try FileManager.default.createDirectory(
            at: directory.appending(path: "nested"),
            withIntermediateDirectories: true
        )
        try "previous executor process\n".write(to: path.path, atomically: true, encoding: .utf8)

        let first = try RawLogSink(path: path)
        first.handle(lines: ["first run"], from: .standardOutput)
        first.end()
        let second = try RawLogSink(path: path)
        second.handle(lines: ["out"], from: .standardOutput)
        second.handle(lines: ["err", ""], from: .standardError)
        second.end()

        #expect(try String(contentsOf: path.path, encoding: .utf8) == "first run\nout\nerr\n\n")
    }
}
