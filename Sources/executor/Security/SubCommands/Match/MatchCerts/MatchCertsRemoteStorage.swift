import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

/// `executor security match certs remote-storage` — fetch certs from AWS S3 and import.
struct MatchCertsRemoteStorage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "remote-storage",
        abstract: "Install certificates from the AWS S3 backend (default)."
    )

    @Argument(
        help: "Bundle identifier. Optional for remote-storage (used only when the regex includes the app name)."
    )
    var appName: String?

    @Option(
        help: "The archive path. With --dry-run, fetched certificates are left here for inspection.",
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
    Dry-run mode: fetch certificates into --directory and list every fetched file, \
    without importing certificates into the keychain.
    """)
    var dryRun: Bool = false

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
            for: "certs",
            verbose: verbose
        )

        let source = try makeRemoteStorageMatchSource(
            remote,
            matchParameters: shared,
            logger: logger,
            verbose: verbose
        )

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
