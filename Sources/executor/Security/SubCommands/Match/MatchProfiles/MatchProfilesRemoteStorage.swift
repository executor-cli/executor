import ArgumentParser
import LoggingKitWrapper
import Path
import SecurityKit

struct MatchProfilesStorage<Storage: MatchStorageOptions>: AsyncParsableCommand {
    static var configuration: CommandConfiguration {
        CommandConfiguration(
            commandName: Storage.commandName,
            abstract: "Install provisioning profiles from \(Storage.description)."
        )
    }

    @Argument(help: "Bundle identifier of the app whose profiles to install.")
    var appName: String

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

    @Flag(help: "Enable verbose logging for each step.")
    var verbose: Bool = false

    @Flag(help: ArgumentHelp(Storage.dryRunHelp))
    var dryRun: Bool = false

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(for: "profiles", verbose: verbose)
        try await storage.withSource(
            shared: shared, directory: directory, logger: logger, verbose: verbose
        ) { source, directory in
            let orchestrator = SecurityKitFactory.makeOrchestratorProfiles(
                source: source,
                logger: logger,
                type: shared.type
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
}
