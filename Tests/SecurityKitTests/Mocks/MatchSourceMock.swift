import Foundation
import Path
@testable import SecurityKit

final class MatchSourceMock: MatchSource, @unchecked Sendable {
    // MARK: - fetchCertificates

    var fetchCertificatesCallsCount = 0
    var fetchCertificatesCalled: Bool {
        fetchCertificatesCallsCount > 0
    }

    var fetchCertificatesReceivedArguments: (
        appName: String?,
        type: MatchCertType,
        directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    )?
    var fetchCertificatesReceivedInvocations: [(
        appName: String?,
        type: MatchCertType,
        directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    )] = []
    var fetchCertificatesReturnValue: [AbsolutePath] = []
    var fetchCertificatesThrowableError: Error?

    func fetchCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> [AbsolutePath] {
        if let error = fetchCertificatesThrowableError {
            throw error
        }
        fetchCertificatesCallsCount += 1
        fetchCertificatesReceivedArguments = (appName, type, directory, platforms, formats)
        fetchCertificatesReceivedInvocations.append((appName, type, directory, platforms, formats))
        return fetchCertificatesReturnValue
    }

    // MARK: - fetchProfiles

    var fetchProfilesCallsCount = 0
    var fetchProfilesCalled: Bool {
        fetchProfilesCallsCount > 0
    }

    var fetchProfilesReceivedArguments: (
        appName: String,
        type: MatchCertType,
        directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    )?
    var fetchProfilesReceivedInvocations: [(
        appName: String,
        type: MatchCertType,
        directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    )] = []
    var fetchProfilesReturnValue: [AbsolutePath] = []
    var fetchProfilesThrowableError: Error?

    func fetchProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> [AbsolutePath] {
        if let error = fetchProfilesThrowableError {
            throw error
        }
        fetchProfilesCallsCount += 1
        fetchProfilesReceivedArguments = (appName, type, directory, formats)
        fetchProfilesReceivedInvocations.append((appName, type, directory, formats))
        return fetchProfilesReturnValue
    }

    // MARK: - dryRunCertificates

    var dryRunCertificatesCallsCount = 0
    var dryRunCertificatesCalled: Bool {
        dryRunCertificatesCallsCount > 0
    }

    var dryRunCertificatesReceivedInvocations: [(
        appName: String?,
        type: MatchCertType,
        directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    )] = []
    var dryRunCertificatesReturnValue: DryRunReport = .init(
        kind: .certificates, pattern: nil, matched: [], unmatched: [], localFiles: []
    )
    var dryRunCertificatesThrowableError: Error?

    func dryRunCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> DryRunReport {
        if let error = dryRunCertificatesThrowableError {
            throw error
        }
        dryRunCertificatesCallsCount += 1
        dryRunCertificatesReceivedInvocations.append((appName, type, directory, platforms, formats))
        return dryRunCertificatesReturnValue
    }

    // MARK: - dryRunProfiles

    var dryRunProfilesCallsCount = 0
    var dryRunProfilesCalled: Bool {
        dryRunProfilesCallsCount > 0
    }

    var dryRunProfilesReceivedInvocations: [(
        appName: String,
        type: MatchCertType,
        directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    )] = []
    var dryRunProfilesReturnValue: DryRunReport = .init(
        kind: .profiles, pattern: nil, matched: [], unmatched: [], localFiles: []
    )
    var dryRunProfilesThrowableError: Error?

    func dryRunProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> DryRunReport {
        if let error = dryRunProfilesThrowableError {
            throw error
        }
        dryRunProfilesCallsCount += 1
        dryRunProfilesReceivedInvocations.append((appName, type, directory, formats))
        return dryRunProfilesReturnValue
    }
}
