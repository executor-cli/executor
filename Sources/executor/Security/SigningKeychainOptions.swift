import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

/// Archive and deploy consume an existing keychain created by match install.
struct SigningKeychainOptions: ParsableArguments {
    @Option(
        name: .customLong("keychain"),
        help: "Existing signing keychain name used by match install, without a path or extension."
    )
    var signingKeychain: String?

    @Option(
        name: .customLong("keychain-password"),
        help: "Password for --keychain. Defaults to KEYCHAIN_PASSWORD, then KEY_PASSWORD."
    )
    var keychainPassword: String?

    func withSigningKeychain(
        command: String,
        logger: (any LoggerWrapper)? = nil,
        verbose: Bool,
        operation: (AbsolutePath?) async throws -> Void
    ) async throws {
        guard let signingKeychain else {
            try await operation(nil)
            return
        }
        guard let password = keychainPassword ?? SecurityEnvironmentVariables.keychainPassword
            ?? SecurityEnvironmentVariables.machinePassword, !password.isEmpty else {
            throw ValidationError("Provide --keychain-password or KEYCHAIN_PASSWORD with --keychain.")
        }

        let logger = try logger ?? LoggerWrapperFactory.makeLoggerKitForCLI(for: command, verbose: verbose)
        let service = SecurityKitFactory.makeKeychainServices(logger: logger, verbose: verbose)
        try await service.withSigningKeychain(name: signingKeychain, password: password) { path in
            try await operation(path)
        }
    }
}
