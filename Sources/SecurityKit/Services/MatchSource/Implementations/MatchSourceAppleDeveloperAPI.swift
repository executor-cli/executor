#if os(macOS)
import AppleDeveloperAPI
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

struct MatchSourceAppleDeveloperAPI: MatchSource, Sendable {
    // The developer API exports public certificates. The signing key may already be local.
    let requiresSigningP12 = false
    private let exporter: any BundleArtifactsExporter
    private let logger: any LoggerWrapper
    private let verbose: Bool
    private let cache: ExportCache

    init(
        credentials: AppleAPICredentials,
        logger: any LoggerWrapper,
        verbose: Bool,
        cache: ExportCache = ExportCache()
    ) throws {
        do {
            self.exporter = try AppleDeveloper.Factory.makeArtifactExporter(
                issuerID: credentials.issuerID,
                privateKeyID: credentials.privateKeyID,
                privateKey: credentials.privateKey
            )
        } catch {
            throw SecurityError.appStoreConnectFetchFailed(reason: String(describing: error))
        }
        self.logger = logger
        self.verbose = verbose
        self.cache = cache
    }

    init(
        exporter: any BundleArtifactsExporter,
        logger: any LoggerWrapper,
        verbose: Bool,
        cache: ExportCache = ExportCache()
    ) {
        self.exporter = exporter
        self.logger = logger
        self.verbose = verbose
        self.cache = cache
    }

    func fetchCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> [AbsolutePath] {
        guard let appName, !appName.isEmpty else {
            throw SecurityError.appStoreConnectFetchFailed(
                reason: "fetchCertificates via apple-developer-api requires --app-name (bundle identifier)"
            )
        }

        let summary = try await export(appName: appName, type: type, into: directory)
        return try summary.certificateFiles.map { try AbsolutePath(validating: $0.path) }
    }

    func fetchProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> [AbsolutePath] {
        let summary = try await export(appName: appName, type: type, into: directory)
        guard !summary.profileFiles.isEmpty else { throw SecurityError.emptyFile }

        return try summary.profileFiles.map { try AbsolutePath(validating: $0.path) }
    }

    func dryRunCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> DryRunReport {
        let local = try await fetchCertificates(
            appName: appName,
            type: type,
            into: directory,
            platforms: platforms,
            formats: formats
        )
        return DryRunReport(
            kind: .certificates,
            pattern: nil,
            matched: local.map(\.basename),
            unmatched: [],
            localFiles: local
        )
    }

    func dryRunProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> DryRunReport {
        let summary = try await export(appName: appName, type: type, into: directory)
        let local = try summary.profileFiles.map { try AbsolutePath(validating: $0.path) }
        return DryRunReport(
            kind: .profiles,
            pattern: nil,
            matched: local.map(\.basename),
            unmatched: [],
            localFiles: local
        )
    }

    private func export(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath
    ) async throws -> ArtifactExportSummary {
        let kinds = Self.distributionKinds(for: type)
        let key = ExportCache.Key(
            appName: appName,
            kinds: kinds.map(\.rawValue).sorted(),
            directory: directory.pathString
        )

        let exporter = exporter
        let logger = logger

        return try await cache.summary(for: key) {
            let kindsList = kinds.map(\.rawValue).joined(separator: ",")
            logger.debug(
                for: MatchSourceAppleDeveloperAPI.self,
                message: "⚙ AppStoreConnect export for \(appName), kinds: \(kindsList)"
            )
            do {
                return try await exporter.exportArtifacts(
                    forBundleIdentifier: appName,
                    to: URL(fileURLWithPath: directory.pathString, isDirectory: true),
                    platforms: [.iOS, .macOS, .universal],
                    distributionKinds: kinds
                )
            } catch {
                throw SecurityError.appStoreConnectFetchFailed(reason: String(describing: error))
            }
        }
    }

    static func distributionKinds(for type: MatchCertType) -> Set<DistributionKind> {
        switch type {
        case .development:
            [.development]
        case .appstore, .notary:
            [.distribution]
        }
    }
}
#endif
