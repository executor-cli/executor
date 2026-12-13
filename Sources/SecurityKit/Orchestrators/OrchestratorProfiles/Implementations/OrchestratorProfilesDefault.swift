import LoggingKitWrapper
import Path

struct OrchestratorProfilesDefault: OrchestratorProfiles {
    private let type: MatchCertType
    private let source: any MatchSource
    private let logger: any LoggerWrapper
    private let matchDryRunPrinter: any MatchDryRunPrinter

    init(
        source: any MatchSource,
        logger: any LoggerWrapper,
        matchDryRunPrinter: any MatchDryRunPrinter,
        type: MatchCertType
    ) {
        self.type = type
        self.source = source
        self.logger = logger
        self.matchDryRunPrinter = matchDryRunPrinter
    }

    func runProfiles(
        appName: String,
        directory: AbsolutePath,
        dryRun: Bool,
        verbose: Bool,
        formats: Set<ProvisioningProfileFormat>
    ) async throws {
        if dryRun {
            let report = try await source.dryRunProfiles(
                appName: appName,
                type: type,
                into: directory,
                formats: formats
            )
            matchDryRunPrinter.report(certs: nil, profiles: report)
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
            matchSource: source,
            logger: logger,
            verbose: verbose,
            openSSL: openSSL
        )

        try await matchService.installProfiles(
            appName,
            type: type,
            directory: directory,
            formats: formats
        )
    }
}
