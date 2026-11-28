import LoggingKitWrapper
import Path

/// Coordinates the `match install` pipeline: keychain setup, profile install, certificate install.
public protocol OrchestratorMatch {
    /// Runs the full match install flow for the given app and shared parameters.
    /// - Parameters:
    ///   - appName: Target app identifier used to filter profiles.
    ///   - directory: Staging directory for downloaded artifacts.
    ///   - shared: Cross-source parameters (cert type, team ID).
    ///   - keychainArgs: Keychain-related options (name, password, p12 password).
    ///   - dryRun: When `true`, audits the bucket without mutating the keychain.
    ///   - verbose: Enables `.info`-level logging for per-step progress.
    func runInstall(
        appName: String,
        directory: AbsolutePath,
        shared: OrchestratorParameter,
        keychainArgs: OrchestratorMatchParameters,
        dryRun: Bool,
        verbose: Bool,
        platforms: Set<MatchPlatform>,
        certificateFormats: Set<CertificateFormat>,
        profileFormats: Set<ProvisioningProfileFormat>
    ) async throws
}
