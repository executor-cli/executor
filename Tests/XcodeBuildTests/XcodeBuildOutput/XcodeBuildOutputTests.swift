import ExecutorCore
import Foundation
import Testing
@testable import XcodeBuild

struct CommandShellDataHandlerLinesTests {
    @Test
    func joinsLinesSplitAcrossChunksAndFlushesTheLastOne() throws {
        let lines = LinesMock()
        let handler = CommandShellDataHandlerLines { lines.append($0) }

        try handler.handle(Data("File.swift:1:2: err".utf8))
        try handler.handle(Data("or: boom\r\nnext\n\nla".utf8))
        try handler.handle(Data("st".utf8))
        handler.end()

        #expect(lines.values == ["File.swift:1:2: error: boom", "next", "", "last"])
    }
}

private final class LinesMock: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String] = []
    var values: [String] {
        lock.withLock { storage }
    }

    func append(_ line: String) {
        lock.withLock { storage.append(line) }
    }
}

struct XcodeBuildDiagnosticTests {
    @Test(arguments: [
        (
            "/p/File.swift:12:5: error: cannot find 'x' in scope",
            XcodeBuildDiagnostic.error("/p/File.swift:12:5: cannot find 'x' in scope")
        ),
        ("/p/File.swift:3:1: warning: unused", .warning("/p/File.swift:3:1: unused")),
        (
            "/p/File.swift:3:1: warning: Unused (in target 'Kit' from project 'App')",
            .warning("/p/File.swift:3:1: Unused")
        ),
        (
            "/p/Tests.swift:8: error: -[CalcTests.T testAdd] : XCTAssertEqual failed",
            .error("/p/Tests.swift:8: -[CalcTests.T testAdd] : XCTAssertEqual failed")
        ),
        (
            "✘ Test adds() recorded an issue at Tests.swift:9:3: Expectation failed: 1 == 2",
            .error("Tests.swift:9:3: adds(): Expectation failed: 1 == 2")
        ),
        (
            "xcodebuild: error: The project does not contain a scheme named \"Missing\".",
            .error("The project does not contain a scheme named \"Missing\".")
        )
    ])
    func parses(line: String, diagnostic: XcodeBuildDiagnostic) {
        #expect(XcodeBuildDiagnostic(line: line) == diagnostic)
    }

    @Test(arguments: ["CompileSwift normal arm64 File.swift", "Test Suite 'All tests' passed", ""])
    func ignoresOtherLines(line: String) {
        #expect(XcodeBuildDiagnostic(line: line) == nil)
    }
}

struct XcodeBuildOutputPrinterTests {
    @Test
    func logsEveryLineAndCountsEachErrorOnce() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let logPath = try AbsolutePath(validating: directory.appending(path: "logs/xcbuild.log").path)
        let printer = try XcodeBuildOutputPrinter(
            logPath: logPath,
            renderer: nil,
            colored: false,
            quiet: true
        )

        printer.print("CompileSwift File.swift", fromStandardError: false)
        printer.print("/p/File.swift:1:1: error: boom", fromStandardError: false)
        printer.print(
            "/p/File.swift:1:1: error: Boom (in target 'Kit' from project 'App')",
            fromStandardError: true
        )
        printer.printSummary()

        #expect(printer.errorCount == 1)
        let log = try String(contentsOf: logPath.path, encoding: .utf8)
        #expect(log == """
        CompileSwift File.swift
        /p/File.swift:1:1: error: boom
        /p/File.swift:1:1: error: Boom (in target 'Kit' from project 'App')

        """)
    }
}

struct XcodeBuildOutputSettingsTests {
    @Test(arguments: [
        ([String: String](), true, true),
        ([:], false, false),
        (["GITLAB_CI": "true"], false, true),
        (["GITLAB_CI": "true", "NO_COLOR": "1"], false, false),
        (["NO_COLOR": "1"], true, false)
    ])
    func colors(environment: [String: String], isTerminal: Bool, colored: Bool) {
        #expect(XcodeBuildOutputSettings
            .isColored(environment: environment, isTerminal: isTerminal) == colored)
    }

    @Test
    func autoUsesTheTerminalRendererOnGitLab() {
        #expect(XcodeBuildOutputSettings()
            .xcbeautifyRenderer(environment: ["GITLAB_CI": "true"]) == .terminal)
        #expect(XcodeBuildOutputSettings()
            .xcbeautifyRenderer(environment: ["GITHUB_ACTIONS": "true"]) == .gitHubActions)
    }
}
