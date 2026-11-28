import LoggingKitWrapper
import Path

public protocol OrchestratorProfiles: Sendable {
    func runProfiles(
        appName: String,
        directory: AbsolutePath,
        dryRun: Bool,
        verbose: Bool,
        formats: Set<ProvisioningProfileFormat>
    ) async throws
}
