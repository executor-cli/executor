import CommandLineKit
import ExecutorCore
import Foundation
import LoggingKitWrapper

struct OpenSSLCommandDefault: OpenSSLCommand, Sendable {
    private let logger: any LoggerWrapper
    private let fileManager: any FileManagerProtocol
    private let verbose: Bool

    init(
        logger: any LoggerWrapper,
        fileManager: any FileManagerProtocol = FileManager.default,
        verbose: Bool = false
    ) {
        self.logger = logger
        self.fileManager = fileManager
        self.verbose = verbose
    }

    /// Single point of entry for `openssl`: callers pass openssl's argv tail and this helper resolves
    /// the binary, so every invocation flows through the same code.
    func runOpenSSL(using parameters: [String]) async throws {
        let command = try CommandRunner.Command(
            fileManager.searchPathForCLI(withName: "openssl"),
            arguments: verbose ? parameters + ["-v"] : parameters
        )
        if verbose {
            print(command.redactedCommandLine)
        }

        let result = try await CommandRunner.run(command)
        logger.debug(
            for: Self.self,
            message: CommandOutputHandlerString().handleOutput(result.stdout).message
        )
    }
}
