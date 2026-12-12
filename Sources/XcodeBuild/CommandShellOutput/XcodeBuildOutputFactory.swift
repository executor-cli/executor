import CommandLineKit
import ExecutorCore
import Foundation

/// The output of one xcodebuild (or docc) run: the handlers to give `CommandRunner`, and what was found.
final class XcodeBuildOutput: @unchecked Sendable {
    let outputHandler: any CommandShellDataHandler
    let errorHandler: any CommandShellDataHandler
    let logPath: AbsolutePath
    private let collector: DiagnosticsCollector

    fileprivate init(pipeline: OutputLinePipeline, collector: DiagnosticsCollector, logPath: AbsolutePath) {
        self.outputHandler = pipeline.handler(for: .standardOutput)
        self.errorHandler = pipeline.handler(for: .standardError)
        self.collector = collector
        self.logPath = logPath
    }

    /// Read once the command ended.
    var diagnostics: [XcodeBuildDiagnostic] {
        collector.diagnostics
    }

    var result: String? {
        collector.result
    }
}

/// Builds the one output pipeline every xcodebuild and docc call uses:
///
///     stdout/stderr → lines ─┬→ raw log (both streams, in order)
///                            ├→ diagnostics
///                            ├→ quiet filter → xcbeautify (formatting only) → console
///                            └→ summary (at the end)
enum XcodeBuildOutputFactory {
    /// - Parameter formatting: `false` for tools xcbeautify does not know (docc): lines are printed as they
    /// are.
    static func make(
        settings: XcodeBuildOutputSettings = .default,
        formatting: Bool = true,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        isTerminal: Bool = isatty(STDOUT_FILENO) == 1
    ) throws -> XcodeBuildOutput {
        let (renderer, colored) = settings.resolved(environment: environment, isTerminal: isTerminal)
        let logPath = try settings.logPath ?? AbsolutePath.currentWorkingDirectory
            .appending(component: "xcbuild.log")
        let collector = DiagnosticsCollector()
        let printer = ConsolePrinter()
        let display: any OutputLineHandler = formatting
            ? XcbeautifyFormatter(renderer: renderer, colored: colored, next: printer)
            : printer
        let chain = try OutputLineFanOut([
            RawLogSink(path: logPath),
            collector,
            QuietFilter(verbosity: settings.verbosity, next: display),
            SummaryPrinter(collector: collector, logPath: logPath, colored: colored)
        ])
        return XcodeBuildOutput(
            pipeline: OutputLinePipeline(next: chain),
            collector: collector,
            logPath: logPath
        )
    }
}

extension CommandRunner {
    /// Runs `command` through `output`; a failure is reported as ``XcodeBuildFailure`` (summary already
    /// printed).
    static func stream(_ command: Command, output: XcodeBuildOutput, verbose: Bool = false) async throws {
        do {
            try await stream(
                command,
                outputHandler: output.outputHandler,
                errorHandler: output.errorHandler,
                verbose: verbose
            )
        } catch let CommandError.nonZeroExit(result) {
            throw XcodeBuildFailure(
                command: command.arguments.first == "xcodebuild" ? "xcodebuild" : command.executable,
                exitCode: result.exitCode,
                result: output.result,
                diagnostics: output.diagnostics,
                logPath: output.logPath
            )
        }
    }
}
