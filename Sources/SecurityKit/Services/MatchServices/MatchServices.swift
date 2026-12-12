import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

public protocol MatchServices: Sendable {
    @discardableResult
    func installProfiles(
        _ appName: String,
        type: MatchCertType,
        directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> MatchInstalledProfiles

    @discardableResult
    func installCertificates(
        appName: String?,
        type: MatchCertType,
        directory: AbsolutePath,
        keychain: String?,
        keychainPassword: String,
        p12Password: String?,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> MatchInstalledCertificates

    /// Install a previously validated batch without fetching a second copy.
    func installProfiles(batch: ProfileInstallation) throws -> MatchInstalledProfiles
    func restoreProfiles(installationID: UUID) throws
    func installCertificates(
        files: [AbsolutePath],
        keychain: String?,
        keychainPassword: String,
        p12Password: String?
    ) async throws -> MatchInstalledCertificates

    func deleteProfiles() throws
}
