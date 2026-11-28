import CommandLineKit
import ExecutorCore
import Foundation

public protocol SecurityServices: Sendable {
    func findIdentity(verbose: Bool) async throws -> String
}

struct SecurityServicesDefault: SecurityServices {
    func findIdentity(
        verbose: Bool
    ) async throws -> String {
        let command = CommandRunner.Command(
            "/usr/bin/security",
            arguments: ["find-identity", "-p", "basic", "-v"]
        )
        if verbose {
            print(command.redactedCommandLine)
        }

        let result = try await CommandRunner.run(command)
        return CommandOutputHandlerString().handleOutput(result.stdout)
    }
}
