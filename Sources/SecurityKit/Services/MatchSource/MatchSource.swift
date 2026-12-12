import ExecutorCore
import Foundation
import Path

/// Source of certificates and provisioning profiles for the `match` workflow.
///
/// Implementations encapsulate where the artifacts come from (encrypted S3 bucket,
/// App Store Connect API, etc.) and return local file paths the caller can install.
public protocol MatchSource: Sendable {
    /// Remote distribution installs must bring their own private key.
    var requiresSigningP12: Bool { get }

    /// Fetches certificate files of the given type into `directory` and returns their local paths.
    ///
    /// `appName` is optional for sources that can enumerate certificates globally (S3),
    /// and required for sources that walk certificates through bundle identifiers (App Store Connect).
    func fetchCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> [AbsolutePath]

    /// Fetches provisioning profile files for `appName` of the given type into `directory`
    /// and returns their local paths.
    func fetchProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> [AbsolutePath]

    /// Performs a dry-run certificate audit: classifies every candidate key/path against the
    /// configured regex (if any), materializes the matched files into `directory`, and returns a
    /// ``DryRunReport``. Unlike ``fetchCertificates(appName:type:into:)``, this method never
    /// throws on empty results — the empty `matched` list is the diagnostic answer.
    func dryRunCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> DryRunReport

    /// Performs a dry-run provisioning-profile audit: classifies every candidate key/path against
    /// the configured regex (if any), materializes the matched files into `directory`, and returns
    /// a ``DryRunReport``. Unlike ``fetchProfiles(appName:type:into:)``, this method never
    /// throws on empty results.
    func dryRunProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> DryRunReport
}

extension MatchSource {
    public var requiresSigningP12: Bool {
        true
    }
}
