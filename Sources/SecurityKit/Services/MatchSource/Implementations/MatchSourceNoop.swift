import ExecutorCore
import Foundation
import Path

/// A `MatchSource` implementation whose fetch and dry-run methods all throw
/// `SecurityError.noopMatchSourceInvoked`.
///
/// Useful for `MatchServices` callers that exercise *source-agnostic* operations
/// (currently only `deleteProfiles()`, which operates purely on the local filesystem)
/// and therefore need a `MatchSource` only to satisfy the constructor — never to
/// actually fetch anything. If any of these methods is ever called, the throw makes
/// the misuse loud rather than silently doing nothing.
struct MatchSourceNoop: MatchSource {
    init() {}

    func fetchCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> [AbsolutePath] {
        throw SecurityError.noopMatchSourceInvoked
    }

    func fetchProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> [AbsolutePath] {
        throw SecurityError.noopMatchSourceInvoked
    }

    func dryRunCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> DryRunReport {
        throw SecurityError.noopMatchSourceInvoked
    }

    func dryRunProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> DryRunReport {
        throw SecurityError.noopMatchSourceInvoked
    }
}
