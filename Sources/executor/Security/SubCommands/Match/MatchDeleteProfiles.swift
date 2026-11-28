import ArgumentParser
import LoggingKitWrapper
import SecurityKit

/// `executor security match delete-profiles` — wipe every installed provisioning profile from the user
/// library.
///
/// Source-agnostic: doesn't touch any fetch backend. A `MatchSourceNoop` is injected to satisfy the
/// `MatchServices` constructor without committing to a backend that won't be used.
struct MatchDeleteProfiles: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "delete-profiles",
        abstract: "Delete every installed provisioning profile from the user library.",
        discussion: ""
    )

    @Flag(help: "Enable verbose logging for each step.")
    var verbose: Bool = false

    @Flag(help: "Dry-run mode: list what would be deleted without touching disk.")
    var dryRun: Bool = false

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
            for: "encrypt",
            verbose: verbose
        )

        if dryRun {
            print("Dry-run: no profiles were deleted.")
            return
        }

        let keychainService = SecurityKitFactory.makeKeychainServices(
            logger: logger,
            verbose: verbose
        )

        let openSSL = SecurityKitFactory.makeOpenSSLService(
            logger: logger,
            openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(
                logger: logger
            ),
            verbose: verbose
        )

        let matchService = MatchServicesFactory.make(
            keychainService: keychainService,
            matchSource: MatchSourceFactory.makeNoop(),
            logger: logger,
            verbose: verbose,
            openSSL: openSSL
        )

        try matchService.deleteProfiles()
    }
}
