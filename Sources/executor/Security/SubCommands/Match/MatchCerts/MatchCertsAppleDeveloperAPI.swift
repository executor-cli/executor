import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

/// `executor security match certs apple-developer-api` — fetch certs from App Store Connect and import.
struct MatchCertsAppleDeveloperAPI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "apple-developer-api",
        abstract: "Install certificates from App Store Connect."
    )

    @Argument(
        help: "Bundle identifier. Required for apple-developer-api."
    )
    var appName: String

    @Option(
        help: "The archive path. With --dry-run, fetched certificates are left here for inspection.",
        completion: .directory
    )
    var directory: AbsolutePath = .temporary

    /// Cross-source flags: certificate type and team id.
    @OptionGroup
    var shared: SharedMatchParameters

    /// App Store Connect credential overrides for the apple-developer-api backend.
    @OptionGroup
    var apple: AppleAPICredentialsOptions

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

        let source = try makeAppleDeveloperAPIMatchSource(
            apple,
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
            platforms: Set(shared.platforms),
            formats: Set<CertificateFormat>(shared.certifcates)
        )
    }
}
