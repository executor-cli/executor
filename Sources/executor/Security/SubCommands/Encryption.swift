import ArgumentParser
import Foundation
import LoggingKitWrapper
import Path
import SecurityKit

enum Encryption {
    struct Options: ParsableArguments {
        @Argument(
            help: "The file path to encrypt/decrypt, or directory path to encrypt recursively",
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var path: AbsolutePath

        @Option(
            help: "The password to decrypt/encrypte file."
        )
        var password: String?

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false

        @Flag(
            help: """
            Enable `.enc` extension when create a new encryption, for decrypt it use the `.enc` file to decrypt content.
            """
        )
        var enableEncExtension: Bool = false
    }

    struct Encrypt: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "encrypt",
            abstract: "Encrypt a file",
            discussion: ""
        )

        @OptionGroup
        var options: Options

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "encrypt",
                verbose: options.verbose
            )
            let openSSL = buildOpenSSLService(
                logger: logger,
                openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(
                    logger: logger,
                    verbose: options.verbose
                ),
                enableEncExtension: options.enableEncExtension,
                verbose: options.verbose
            )
            let encryptionService = EncryptionServiceFactory.make(
                logger: logger,
                verbose: options.verbose,
                openSSL: openSSL
            )

            try await encryptionService.encrypt(
                path: options.path,
                using: options.password ?? SecurityEnvironmentVariables.encryptionSecret
            )
        }
    }

    struct Decrypt: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "decrypt",
            abstract: "Decrypt a file",
            discussion: ""
        )

        @OptionGroup
        var options: Options

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "encrypt",
                verbose: options.verbose
            )
            let openSSL = buildOpenSSLService(
                logger: logger,
                openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(
                    logger: logger,
                    verbose: options.verbose
                ),
                enableEncExtension: options.enableEncExtension,
                verbose: options.verbose
            )
            let encryptionService = EncryptionServiceFactory.make(
                logger: logger,
                verbose: options.verbose,
                openSSL: openSSL
            )

            try await encryptionService.decrypt(
                path: options.path,
                using: options.password ?? SecurityEnvironmentVariables.encryptionSecret
            )
        }
    }

    private static func buildOpenSSLService(
        logger: any LoggerWrapper,
        openSSLCommand: any OpenSSLCommand,
        enableEncExtension: Bool,
        verbose: Bool
    ) -> any OpenSSLService {
        if enableEncExtension {
            SecurityKitFactory.makeOpenSSLServiceEncExtension(
                logger: logger,
                openSSLCommand: openSSLCommand,
                verbose: verbose
            )
        } else {
            SecurityKitFactory.makeOpenSSLService(
                logger: logger,
                openSSLCommand: openSSLCommand,
                verbose: verbose
            )
        }
    }
}
