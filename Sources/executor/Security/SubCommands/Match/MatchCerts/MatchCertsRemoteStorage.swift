import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

struct MatchCertsStorage<Storage: MatchStorageOptions>: AsyncParsableCommand {
    static var configuration: CommandConfiguration {
        CommandConfiguration(
            commandName: Storage.commandName,
            abstract: "Install certificates from \(Storage.description)."
        )
    }

    @Argument(
        help: "Bundle identifier. Optional for remote-storage (used only when the regex includes the app name)."
    )
    var appName: String?

    @Option(
        help: "Parent directory for fetched signing assets.",
        completion: .directory
    )
    var directory: AbsolutePath = .temporary

    /// Cross-source flags: certificate type and team id.
    @OptionGroup
    var shared: SharedMatchParameters

    @OptionGroup
    var storage: Storage

    /// Keychain selection flags (target keychain + its password).
    @OptionGroup
    var keychainArgs: MatchKeychainArguments

    @Flag(help: "Enable verbose logging for each step.")
    var verbose: Bool = false

    @Flag(help: ArgumentHelp(Storage.dryRunHelp))
    var dryRun: Bool = false

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
            for: "certs",
            verbose: verbose
        )

        try await storage.withSource(
            shared: shared, directory: directory, logger: logger, verbose: verbose
        ) { source, directory in
            let orchestrator = SecurityKitFactory.makeOrchestratorCerts(
                source: source,
                logger: logger
            )

            try await orchestrator.runCerts(
                appName: appName,
                directory: directory,
                shared: OrchestratorParameter(
                    teamID: shared.teamID,
                    type: shared.type
                ),
                keychainArgs: OrchestratorMatchParameters(
                    keychain: keychainArgs.keychain,
                    keychainPassword: keychainArgs.keychainPassword,
                    p12Password: keychainArgs.p12Password
                ),
                dryRun: dryRun,
                verbose: verbose,
                platforms: Set<MatchPlatform>(shared.platforms),
                formats: Set<CertificateFormat>(shared.certifcates)
            )
        }
    }
}
