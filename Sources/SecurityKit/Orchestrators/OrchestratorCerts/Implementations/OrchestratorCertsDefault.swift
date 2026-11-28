import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

struct OrchestratorCertsDefault: OrchestratorCerts {
    private let source: any MatchSource
    private let matchDryRunPrinter: any MatchDryRunPrinter
    private let logger: any LoggerWrapper

    init(
        source: any MatchSource,
        matchDryRunPrinter: any MatchDryRunPrinter,
        logger: any LoggerWrapper
    ) {
        self.source = source
        self.matchDryRunPrinter = matchDryRunPrinter
        self.logger = logger
    }

    func runCerts(
        appName: String?,
        directory: AbsolutePath,
        shared: OrchestratorParameter,
        keychainArgs: OrchestratorMatchParameters,
        dryRun: Bool,
        verbose: Bool,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws {
        if dryRun {
            let report = try await source.dryRunCertificates(
                appName: appName,
                type: shared.type,
                into: directory,
                platforms: platforms,
                formats: formats
            )
            matchDryRunPrinter.report(certs: report, profiles: nil)
            return
        }

        // Pre-validate everything BEFORE any side effects so failure modes are clean and the
        // filesystem isn't left half-baked. Order: keychain first (most actionable error),
        // then machine password.
        let resolvedKeychainPw = keychainArgs.keychainPassword
            ?? SecurityEnvironmentVariables.keychainPassword
        let resolvedP12Password = keychainArgs.p12Password
            ?? SecurityEnvironmentVariables.p12Password

        let keychainService = SecurityKitFactory.makeKeychainServices(
            logger: logger,
            verbose: verbose
        )

        if let keychain = keychainArgs.keychain, !keychainService.exists(name: keychain) {
            guard let pw = resolvedKeychainPw else {
                throw SecurityError.keychainNotFound(name: keychain)
            }

            try await keychainService.createKeychain(name: keychain, using: pw)
        }

        guard let keychainPw = resolvedKeychainPw else {
            throw SecurityError.notFoundMachinePassword
        }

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

        try await matchService.installCertificates(
            appName: appName,
            type: shared.type,
            directory: directory,
            keychain: keychainArgs.keychain,
            keychainPassword: keychainPw,
            p12Password: resolvedP12Password,
            platforms: platforms,
            formats: formats
        )
    }
}
