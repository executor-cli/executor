import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

/// `executor security match install remote-storage` — fetch certs and profiles from AWS S3 and install them.
struct MatchInstallRemoteStorage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "remote-storage",
        abstract: "Install certs + profiles from the AWS S3 backend (default)."
    )

    @Argument(help: "Bundle identifier of the app whose certs and profiles to install.")
    var appName: String

    @Option(
        help: """
        The archive path. With --dry-run, fetched certificates and profiles are left here for inspection.
        """,
        completion: .directory
    )
    var directory: AbsolutePath = .temporary

    /// Cross-source flags: certificate type and team id.
    @OptionGroup
    var shared: SharedMatchParameters

    /// AWS S3 connection flags for the remote-storage backend.
    @OptionGroup
    var remote: RemoteStorageMatchParameters

    /// Keychain selection flags (target keychain + its password).
    @OptionGroup
    var keychainArgs: MatchKeychainArguments

    @Flag(help: "Enable verbose logging for each step.")
    var verbose: Bool = false

    @Flag(help: """
    Dry-run mode: fetch certificates and profiles into --directory and list every \
    fetched file, without importing certificates into the keychain or moving \
    profiles into ~/Library/MobileDevice/Provisioning Profiles.
    """)
    var dryRun: Bool = false

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(for: "encrypt", verbose: verbose)
        let source = try makeRemoteStorageMatchSource(
            remote,
            matchParameters: shared,
            logger: logger,
            verbose: verbose
        )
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
