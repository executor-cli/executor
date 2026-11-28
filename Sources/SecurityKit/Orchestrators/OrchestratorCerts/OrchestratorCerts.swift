import LoggingKitWrapper
import Path

public protocol OrchestratorCerts: Sendable {
    func runCerts(
        appName: String?,
        directory: AbsolutePath,
        shared: OrchestratorParameter,
        keychainArgs: OrchestratorMatchParameters,
        dryRun: Bool,
        verbose: Bool,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws
}
