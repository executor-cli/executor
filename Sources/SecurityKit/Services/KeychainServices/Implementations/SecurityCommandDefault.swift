import CommandLineKit
import ExecutorCore
import Foundation

struct SecurityCommandDefault: SecurityCommand {
    private let fileManager: FileManagerProtocol
    private let verbose: Bool

    init(
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false
    ) {
        self.fileManager = fileManager
        self.verbose = verbose
    }

    func runSecurity(using parameters: [String]) async throws {
        _ = try await runSecurityOutput(parameters)
    }

    func runSecurityReturnString(using parameters: [String]) async throws -> String {
        try await CommandOutputHandlerString().handleOutput(runSecurityOutput(parameters))
    }

    func runSecurityReturnStrings(using parameters: [String]) async throws -> [String] {
        try await CommandOutputHandlerStringArray().handleOutput(runSecurityOutput(parameters))
    }

    private func runSecurityOutput(_ parameters: [String]) async throws -> Data {
        let command = try CommandRunner.Command(
            fileManager.searchPathForCLI(withName: "security"),
            arguments: parameters
        )
        if verbose {
            print(command.redactedCommandLine)
        }
        let result = try await CommandRunner.run(command)
        if KeychainPreference.allCases.contains(where: { $0.arguments == parameters }) {
            try KeychainPreference.validateOutput(result)
        }
        return result.stdout
    }
}
