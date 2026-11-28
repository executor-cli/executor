import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

/// `executor security match profiles remote-storage` — fetch profiles from AWS S3 and install them.
struct MatchProfilesRemoteStorage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "remote-storage",
        abstract: "Install provisioning profiles from the AWS S3 backend (default)."
    )

    @Argument(help: "Bundle identifier of the app whose profiles to install.")
    var appName: String

    @Option(
        help: "The archive path. With --dry-run, fetched profiles are left here for inspection.",
        completion: .directory
    )
    var directory: AbsolutePath = .temporary

    /// Cross-source flags: certificate type and team id.
    @OptionGroup
    var shared: SharedMatchParameters

    /// AWS S3 connection flags for the remote-storage backend.
    @OptionGroup
    var remote: RemoteStorageMatchParameters

    @Flag(help: "Enable verbose logging for each step.")
    var verbose: Bool = false

    @Flag(help: """
    Dry-run mode: fetch profiles into --directory and list every fetched file, \
    without moving profiles into ~/Library/MobileDevice/Provisioning Profiles.
    """)
    var dryRun: Bool = false

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(for: "profiles", verbose: verbose)
        let source = try makeRemoteStorageMatchSource(
            remote,
            matchParameters: shared,
            logger: logger,
            verbose: verbose
        )
        let orchestrator = SecurityKitFactory.makeOrchestratorProfiles(
            source: source,
            logger: logger
        )

        try await orchestrator.runProfiles(
            appName: appName,
            directory: directory,
            dryRun: dryRun,
            verbose: verbose,
            formats: shared.platforms.profileFormats
        )
    }
}
