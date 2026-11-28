import CommandLineKit
import ExecutorCore
import Foundation

public protocol CodesignServices: Sendable {
    func codesign(
        parameters: [String],
        verbose: Bool
    ) async throws
}

struct CodesignServicesDefault: CodesignServices {
    func codesign(
        parameters: [String],
        verbose: Bool = false
    ) async throws {
        let command = CommandRunner.Command("/usr/bin/codesign", arguments: parameters)
        if verbose {
            print("execution command:")
            print(command.redactedCommandLine)
        }

        _ = try await CommandRunner.run(command, outputHandler: .default)
    }
}
