import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path
import RemoteFilesStorage

struct MatchSourceRemoteStorage: MatchSource, Sendable {
    private let s3Storage: any RemoteFilesStorage
    private let encryptionService: any EncryptionService
    private let matchRegex: any MatchRegex
    private let password: String?
    private let logger: any LoggerWrapper
    private let verbose: Bool
    private let teamID: String?

    init(
        s3Storage: any RemoteFilesStorage,
        encryptionService: any EncryptionService,
        matchRegex: any MatchRegex,
        password: String?,
        logger: any LoggerWrapper,
        verbose: Bool,
        teamID: String?
    ) {
        self.s3Storage = s3Storage
        self.encryptionService = encryptionService
        self.matchRegex = matchRegex
        self.password = password
        self.logger = logger
        self.verbose = verbose
        self.teamID = teamID
    }

    func fetchSigningAssets(
        _ request: MatchAssetRequest,
        into directory: AbsolutePath
    ) async throws -> (certificates: [AbsolutePath], profiles: [AbsolutePath]) {
        let selection = try await selectAssets(request)
        let certificates = selection.certificates.matched
        let profiles = selection.profiles.matched
        guard !certificates.isEmpty else { throw SecurityError.notFoundCert }
        guard certificates.contains(where: { $0.lowercased().hasSuffix(".p12") }) else {
            throw SecurityError.missingSigningP12
        }
        guard !profiles.isEmpty else { throw SecurityError.missingProvisioningProfiles }

        // Finish the entire download before decrypting any file.
        let files = try await materialize(keys: certificates + profiles, into: directory)
        return (Array(files.prefix(certificates.count)), Array(files.dropFirst(certificates.count)))
    }

    func dryRunSigningAssets(
        _ request: MatchAssetRequest,
        into directory: AbsolutePath
    ) async throws -> (certificates: DryRunReport, profiles: DryRunReport) {
        let selection = try await selectAssets(request)
        let profiles = try await audit(selection.profiles, kind: .profiles, into: directory)
        let certificates = try await audit(selection.certificates, kind: .certificates, into: directory)
        return (certificates, profiles)
    }

    private func selectAssets(
        _ request: MatchAssetRequest
    ) async throws -> (certificates: Selection, profiles: Selection) {
        let keys = try await listKeys()
        let certificates = matchRegex.certs(
            type: request.type,
            platforms: request.platforms,
            teamID: teamID,
            formats: request.certificateFormats
        )
        let profiles = matchRegex.profiles(
            type: request.type,
            appName: request.appName,
            teamID: teamID,
            formats: request.profileFormats
        )
        return (Selection(keys, pattern: certificates), Selection(keys, pattern: profiles))
    }

    func fetchCertificates(
        appName: String?,
        type: MatchCertType,
        into directory: Path.AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> [Path.AbsolutePath] {
        let pattern = matchRegex.certs(
            type: type,
            platforms: platforms,
            teamID: teamID,
            formats: formats
        )
        let selection = try await Selection(listKeys(), pattern: pattern)
        guard !selection.matched.isEmpty else { throw SecurityError.notFoundCert }

        return try await materialize(keys: selection.matched, into: directory)
    }

    func fetchProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> [AbsolutePath] {
        let regex = matchRegex.profiles(type: type, appName: appName, teamID: teamID, formats: formats)
        let selection = try await Selection(listKeys(), pattern: regex)
        guard !selection.matched.isEmpty else { throw SecurityError.emptyFile }

        return try await materialize(keys: selection.matched, into: directory)
    }

    func dryRunCertificates(
        appName _: String?,
        type: MatchCertType,
        into directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> DryRunReport {
        let pattern = matchRegex.certs(
            type: type,
            platforms: platforms,
            teamID: teamID,
            formats: formats
        )
        return try await audit(Selection(listKeys(), pattern: pattern), kind: .certificates, into: directory)
    }

    func dryRunProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> DryRunReport {
        let pattern = matchRegex.profiles(type: type, appName: appName, teamID: teamID, formats: formats)
        return try await audit(Selection(listKeys(), pattern: pattern), kind: .profiles, into: directory)
    }

    private struct Selection {
        let pattern: String
        var matched: [String] = []
        var unmatched: [String] = []

        init(_ keys: [String], pattern: String) {
            self.pattern = pattern
            for key in keys {
                if key.range(of: pattern, options: .regularExpression) != nil {
                    matched.append(key)
                } else {
                    unmatched.append(key)
                }
            }
        }
    }

    private func listKeys() async throws -> [String] {
        logger.debug(for: Self.self, message: "[match-source] listing remote signing assets")
        let keys = try await s3Storage.ls(key: "")
        logger.debug(for: Self.self, message: "[match-source] listed \(keys.count) objects")
        return keys
    }

    private func audit(
        _ selection: Selection,
        kind: DryRunReport.Kind,
        into directory: AbsolutePath
    ) async throws -> DryRunReport {
        let files = try await materialize(keys: selection.matched, into: directory)
        return DryRunReport(
            kind: kind,
            pattern: selection.pattern,
            matched: selection.matched,
            unmatched: selection.unmatched,
            localFiles: files
        )
    }

    private func materialize(keys: [String], into directory: AbsolutePath) async throws -> [AbsolutePath] {
        let destinations = try keys.map { key -> AbsolutePath in
            let components = key.split(separator: "/", omittingEmptySubsequences: false)
            guard !components.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) else {
                throw SecurityError.invalidSigningAsset(key)
            }

            return try directory.appending(RelativePath(validating: key))
        }

        logger.debug(for: Self.self, message: "[match-source] downloading \(keys.count) objects")
        for (key, destination) in zip(keys, destinations) {
            // The directory overload treats a key as a prefix and issues another ListObjects request.
            let data = try await s3Storage.get(key: key)
            guard !data.isEmpty else { throw SecurityError.invalidSigningAsset(key) }

            try FileManager.default.createDirectory(
                at: destination.parentDirectory.path,
                withIntermediateDirectories: true
            )
            try data.write(to: destination.path, options: .atomic)
        }
        logger.debug(for: Self.self, message: "[match-source] downloaded \(keys.count) objects")

        logger.debug(for: Self.self, message: "[match-source] decrypting signing assets")
        for file in destinations {
            try await encryptionService.decrypt(path: file, using: password)
        }
        logger.debug(for: Self.self, message: "[match-source] decrypted signing assets")
        return destinations
    }
}
