import Foundation
import Testing
@preconcurrency import XcbeautifyLib
@testable import XcodeBuild

struct XcbeautifyFormatterTests {
    private func format(
        _ batches: [[String]],
        renderer: Renderer = .terminal,
        stream: OutputStreamKind = .standardOutput
    ) -> [String] {
        let printer = OutputLineHandlerMock()
        let formatter = XcbeautifyFormatter(renderer: renderer, colored: false, next: printer)
        batches.forEach { formatter.handle(lines: $0, from: stream) }
        formatter.end()
        #expect(printer.endCallsCount == 1)
        return printer.lines
    }

    @Test
    func concurrentFormattersKeepDiagnosticsIndependent() async {
        await withTaskGroup(of: Void.self) { group in
            for index in 0 ..< 32 {
                group.addTask {
                    let path = "/project/File\(index).swift"
                    let output = format([["\(path):21:30: error: failure"]], renderer: .gitHubActions)
                    #expect(output.count == 1)
                    #expect(output.first?.contains("::error file=\(path),line=21,col=30::") == true)
                }
            }
        }
    }

    /// The source line and caret after a diagnostic must survive any chunking.
    @Test
    func oneLinePerBatchGivesTheSameOutputAsOneBatch() throws {
        let log = try recordedXcodebuildLog("build-error")
        let whole = format([log])
        #expect(format(log.map { [$0] }) == whole)
        let error = try #require(whole.first { $0.contains("cannot convert value of type 'String'") })
        #expect(error.contains("21 | let fixtureBuildError: Int = \"not an int\""), "\(error)")
    }

    @Test
    func gitHubActionsRendererEmitsAnnotations() throws {
        let output = try format([recordedXcodebuildLog("build-error")], renderer: .gitHubActions)
            .joined(separator: "\n")
        #expect(
            output.contains("::error file=/project/CalculatorKit/Arithmetic.swift,line=21,col=30::"),
            "\(output)"
        )
        #expect(
            output.contains("::warning file=/project/CalculatorKit/Arithmetic.swift,line=17,col=10::"),
            "\(output)"
        )
    }

    @Test
    func unrecognisedLinesAreDroppedOnStdoutButKeptOnStderr() {
        #expect(format([["some tool chatter"]]) == [])
        #expect(format([["some tool chatter"]], stream: .standardError) == ["some tool chatter"])
    }
}

struct QuietFilterTests {
    private func filter(_ verbosity: XcodeBuildOutputSettings.Verbosity) throws -> [String] {
        let next = OutputLineHandlerMock()
        let filter = QuietFilter(verbosity: verbosity, next: next)
        try filter.handle(lines: recordedXcodebuildLog("build-error"), from: .standardOutput)
        filter.end()
        #expect(next.endCallsCount == 1)
        return next.lines
    }

    @Test
    func quieterKeepsErrorsWithTheirSourceLines() throws {
        let lines = try filter(.errors)
        #expect(lines
            .contains { $0.hasSuffix("error: cannot convert value of type 'String' to specified type 'Int'")
            })
        #expect(lines.contains("21 | let fixtureBuildError: Int = \"not an int\""))
        #expect(lines.contains("** BUILD FAILED **"))
        #expect(!lines.contains { $0.contains("warning: fixture warning") && !$0.hasPrefix(" ") })
    }

    @Test
    func quietAlsoKeepsWarnings() throws {
        let lines = try filter(.warningsAndErrors)
        #expect(lines.contains { $0.hasSuffix("warning: fixture warning") })
        #expect(lines.count < 40, "\(lines.count) lines kept")
    }

    @Test
    func allKeepsEveryLine() throws {
        #expect(try filter(.all) == recordedXcodebuildLog("build-error"))
    }
}

struct XcodeBuildOutputSettingsTests {
    @Test(arguments: [
        (["GITHUB_ACTIONS": "true"], true, Renderer.gitHubActions, true),
        (["TF_BUILD": "True"], false, Renderer.azureDevOpsPipelines, false),
        (["TEAMCITY_VERSION": "2026.1"], false, Renderer.teamcity, false),
        (["GITLAB_CI": "true"], false, Renderer.terminal, true),
        (["GITLAB_CI": "true", "NO_COLOR": "1"], false, Renderer.terminal, false),
        ([:], false, Renderer.terminal, false),
        ([:], true, Renderer.terminal, true),
        (["NO_COLOR": "1"], true, Renderer.terminal, false)
    ])
    func autoRenderer(environment: [String: String], isTerminal: Bool, renderer: Renderer, colored: Bool) {
        let resolved = XcodeBuildOutputSettings.default.resolved(
            environment: environment,
            isTerminal: isTerminal
        )
        #expect(resolved.renderer == renderer)
        #expect(resolved.colored == colored)
    }

    @Test
    func explicitRendererWins() {
        let settings = XcodeBuildOutputSettings(renderer: .terminal)
        #expect(settings.resolved(environment: ["GITHUB_ACTIONS": "true"], isTerminal: false)
            .renderer == .terminal)
    }
}
