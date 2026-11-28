import CommandLineKit
import Foundation

extension CommandRunner {
    /// Runs `command` and returns its stdout, trimmed of surrounding newlines.
    ///
    /// - Parameter verbose: Prints the command line before running it.
    /// - Throws: `CommandError.nonZeroExit` carrying stdout, stderr and the exit code.
    static func output(of command: Command, verbose: Bool = false) async throws -> String {
        if verbose {
            print(command.commandLine)
        }
        let result = try await run(command)
        return CommandOutputHandlerString().handleOutput(result.stdout)
    }

    /// Runs `command`, handing stdout and stderr to the handlers as they arrive.
    ///
    /// - Parameter verbose: Prints the command line before running it.
    /// - Throws: `CommandError.nonZeroExit` carrying stdout, stderr and the exit code.
    static func stream(
        _ command: Command,
        outputHandler: any CommandShellDataHandler,
        errorHandler: any CommandShellDataHandler,
        verbose: Bool = false
    ) async throws {
        if verbose {
            print("execution command:")
            print(command.commandLine)
        }
        _ = try await run(command, outputHandler: outputHandler, errorHandler: errorHandler)
    }
}

extension CommandRunner.Command {
    /// The executable followed by its arguments, space separated.
    var commandLine: String {
        ([executable] + arguments).joined(separator: " ")
    }
}
