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

    /// Runs `command` printing its stdout as it arrives, then hands stdout followed by stderr to `logs`, on
    /// failure too.
    ///
    /// stderr is printed in full once the command ends, on success too: the Swift compiler writes its
    /// warnings there. On failure the error is rethrown after printing it.
    ///
    /// - Parameter verbose: Prints the command line before running it.
    /// - Throws: `CommandError.nonZeroExit` carrying stdout, stderr and the exit code.
    static func runLogged(
        _ command: Command,
        logs: any CommandShellDataHandler,
        verbose: Bool = false
    ) async throws {
        if verbose {
            print("execution command:")
            print(command.commandLine)
        }

        let result: CommandResult
        do {
            result = try await run(command, outputHandler: CommandShellDataHandlerDefault())
        } catch let CommandError.nonZeroExit(failed) {
            try CommandShellDataHandlerDefault().handle(failed.stderr)
            // A failed test run is the one a report is needed for.
            try? logs.handle(failed.stdout + failed.stderr)
            throw CommandError.nonZeroExit(failed)
        }
        FileHandle.standardError.write(result.stderr)
        try logs.handle(result.stdout + result.stderr)
    }
}

extension CommandRunner.Command {
    /// The executable followed by its arguments, space separated.
    var commandLine: String {
        ([executable] + arguments).joined(separator: " ")
    }
}
