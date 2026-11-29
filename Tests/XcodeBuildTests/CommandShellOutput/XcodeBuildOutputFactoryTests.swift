import ExecutorCore
import Foundation
import Testing
@testable import XcodeBuild

struct SummaryPrinterTests {
    private let logPath =
        AbsolutePath(argument: "/tmp/xcbuild.log")! // swiftlint:disable:this force_unwrapping

    private func collect(_ log: String) throws -> DiagnosticsCollector {
        let collector = DiagnosticsCollector()
        try collector.handle(lines: recordedXcodebuildLog(log), from: .standardOutput)
        return collector
    }

    @Test
    func buildFailureSummary() throws {
        let summary = try SummaryPrinter.summary(of: collect("build-error"), logPath: logPath, colored: false)
        #expect(summary.contains("── BUILD FAILED · 1 error · 0 test failures · 1 warning"), "\(summary)")
        #expect(summary.contains(
            "✖ /project/CalculatorKit/Arithmetic.swift:21:30: cannot convert value of type 'String' to specified type 'Int'"
        ), "\(summary)")
        #expect(
            summary.contains("⚠ /project/CalculatorKit/Arithmetic.swift:17:10: Fixture warning"),
            "\(summary)"
        )
        #expect(summary.hasSuffix("Full log: /tmp/xcbuild.log"))
    }

    @Test
    func failureSummaryNamesTheTests() throws {
        let summary = try SummaryPrinter.summary(
            of: collect("test-failure"),
            logPath: logPath,
            colored: false
        )
        #expect(summary.contains("TEST FAILED · 0 errors · 2 test failures"), "\(summary)")
        #expect(summary.contains("✖ fixtureFailure() CalculatorTests.swift:16:9: "), "\(summary)")
    }

    @Test
    func locationsUnderTheCurrentDirectoryAreRelative() {
        let current = FileManager.default.currentDirectoryPath
        #expect(SummaryPrinter
            .relativeToCurrentDirectory("\(current)/Sources/A.swift:3:1") == "Sources/A.swift:3:1")
        #expect(SummaryPrinter.relativeToCurrentDirectory("/elsewhere/A.swift:3") == "/elsewhere/A.swift:3")
    }

    @Test
    func nothingIsPrintedWithoutResultNorDiagnostics() {
        var written: [String] = []
        let printer = SummaryPrinter(collector: DiagnosticsCollector(), logPath: logPath, colored: false) {
            written.append($0)
        }
        printer.end()
        #expect(written.isEmpty)
    }

    @Test
    func failureDescriptionIsShort() throws {
        let failure = try XcodeBuildFailure(
            command: "xcodebuild",
            exitCode: 65,
            result: "BUILD FAILED",
            diagnostics: collect("build-error").diagnostics,
            logPath: logPath
        )
        #expect(
            failure.description == "xcodebuild exited with 65 (BUILD FAILED): 1 error(s), 0 test failure(s), "
                + "see the summary above. Full log: /tmp/xcbuild.log"
        )
    }
}

struct XcodeBuildOutputFactoryTests {
    /// The whole chain, fed in uneven chunks on both streams: the log keeps every line, diagnostics are
    /// found.
    @Test
    func chainLogsEverythingAndCollectsDiagnostics() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "output-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let logPath = try AbsolutePath(validating: directory.appending(path: "xcbuild.log").path)
        let output = try XcodeBuildOutputFactory.make(
            settings: XcodeBuildOutputSettings(verbosity: .errors, logPath: logPath),
            environment: [:],
            isTerminal: false
        )
        let log = try recordedXcodebuildLog("build-error").joined(separator: "\n")
        let bytes = Array(log.utf8)
        var offset = 0
        while offset < bytes.count {
            let end = min(offset + 777, bytes.count)
            try output.outputHandler.handle(Data(bytes[offset ..< end]))
            offset = end
        }
        try output.errorHandler.handle(Data("xcodebuild: error: something on stderr\n".utf8))
        output.outputHandler.end()
        output.errorHandler.end()

        let written = try String(contentsOf: logPath.path, encoding: .utf8)
        #expect(written.contains(log.trimmingCharacters(in: .newlines)))
        #expect(written.contains("xcodebuild: error: something on stderr"))
        #expect(output.result == "BUILD FAILED")
        #expect(output.diagnostics.count { $0.kind == .error } == 2)
    }
}
