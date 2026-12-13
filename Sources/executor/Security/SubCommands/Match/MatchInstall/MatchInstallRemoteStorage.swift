import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

struct MatchInstallStorage<Storage: MatchStorageOptions>: AsyncParsableCommand {
    static var configuration: CommandConfiguration {
        CommandConfiguration(
            commandName: Storage.commandName,
            abstract: "Install certificates and profiles from \(Storage.description)."
        )
    }

    @Argument(help: "Bundle identifier of the app whose certs and profiles to install.")
    var appName: String

    @Option(
        help: """
        Parent directory for fetched signing assets.
        """,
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
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(for: "encrypt", verbose: verbose)
        try await storage.withSource(
            shared: shared, directory: directory, logger: logger, verbose: verbose
        ) { source, directory in
            let keychainService = SecurityKitFactory.makeKeychainServices(
                logger: logger,
                verbose: verbose
            )
            let openSSLService = SecurityKitFactory.makeOpenSSLService(
                logger: logger,
                openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(logger: logger),
                verbose: verbose
            )
            let matchService = MatchServicesFactory.make(
                keychainService: keychainService,
                matchSource: source,
                logger: logger,
                verbose: verbose,
                openSSL: openSSLService
            )
            let orchestrator = SecurityKitFactory.makeOrchestratorMatch(
                source: source,
                logger: logger,
                openSSLService: openSSLService,
                matchService: matchService,
                keychainService: keychainService,
                verbose: verbose
            )

            try await orchestrator.runInstall(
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
                certificateFormats: Set<CertificateFormat>(shared.certifcates),
                profileFormats: shared.platforms.profileFormats
            )
        }
    }
}
