import CommandLineKit
import ExecutorCore
import Foundation

struct XcodeBuildOutputDefault: XcodeBuildOutput {
    let settings: XcodeBuildOutputSettings
    let formatting: Bool
    var environment = ProcessInfo.processInfo.environment
    var isTerminal = isatty(STDOUT_FILENO) == 1

    func run(_ command: CommandRunner.Command, verbose: Bool) async throws {
        let printer = try XcodeBuildOutputPrinter(
            logPath: settings.logPath ?? .currentWorkingDirectory.appending(component: "xcbuild.log"),
            renderer: formatting ? settings.xcbeautifyRenderer(environment: environment) : nil,
            colored: XcodeBuildOutputSettings.isColored(environment: environment, isTerminal: isTerminal),
            quiet: settings.quiet
        )
        defer { printer.printSummary() }
        do {
            try await CommandRunner.stream(
                command,
                outputHandler: CommandShellDataHandlerLines { printer.print($0, fromStandardError: false) },
                errorHandler: CommandShellDataHandlerLines { printer.print($0, fromStandardError: true) },
                verbose: verbose
            )
        } catch let CommandError.nonZeroExit(result) {
            throw XcodeBuildOutputError.failed(
                exitCode: result.exitCode,
                errors: printer.errorCount,
                logPath: printer.logPath
            )
        }
    }
}
