import CommandLineKit
import CommandLineKitExtensions
import Foundation
import Testing

struct CommandErrorDescriptionTests {
    @Test
    func given_non_zero_exit_with_stderr_when_interpolated_then_contains_status_and_stderr() {
        let error: any Error = CommandError.nonZeroExit(
            CommandResult(exitCode: 1, stderr: Data("bad decrypt\n".utf8))
        )

        #expect("\(error)" == "Command exited with status 1: bad decrypt")
    }

    @Test
    func given_non_zero_exit_without_stderr_when_interpolated_then_contains_status_only() {
        let error: any Error = CommandError.nonZeroExit(CommandResult(exitCode: 3))

        #expect("\(error)" == "Command exited with status 3")
    }

    @Test
    func given_executable_not_found_when_interpolated_then_names_executable() {
        let error: any Error = CommandError.executableNotFound("openssl")

        #expect("\(error)" == "Executable 'openssl' not found.")
    }
}
