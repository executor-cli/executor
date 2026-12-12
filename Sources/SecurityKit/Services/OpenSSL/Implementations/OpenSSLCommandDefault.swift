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

    func inspect(using arguments: [String], input: Data) async throws -> Data {
        let command = try CommandRunner.Command(
            fileManager.searchPathForCLI(withName: "openssl"),
            arguments: arguments,
            standardInput: .data(input)
        )
        return try await CommandRunner.run(command).stdout
    }

    /// Single point of entry for `openssl`: callers pass openssl's argv tail and this helper resolves
    /// the binary, so every invocation flows through the same code.
    func runOpenSSL(using parameters: [String]) async throws {
        let command = try CommandRunner.Command(
            fileManager.searchPathForCLI(withName: "openssl"),
            arguments: parameters
        )

        if verbose {
            logger.info(
                for: Self.self,
                message: "[openssl] \(command.redactedCommandLine)"
            )
        }

        let result = try await CommandRunner.run(command)

        if verbose {
            logger.debug(
                for: Self.self,
                message: CommandOutputHandlerString().handleOutput(result.stdout).message
            )
        }
    }
}
