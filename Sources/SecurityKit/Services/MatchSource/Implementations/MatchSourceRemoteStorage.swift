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
        let (_, matched, _) = try await classify(pattern: pattern)
        logger.debug(for: Self.self, message: "⚙ Certs :")
        logger.debug(for: Self.self, message: matched.joined(separator: ", ").message)
        return try await materialize(keys: matched, into: directory)
    }

    func fetchProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> [AbsolutePath] {
        let regex = matchRegex.profiles(type: type, appName: appName, teamID: teamID, formats: formats)
        let (all, matched, _) = try await classify(pattern: regex)
        logger.debug(for: Self.self, message: "the regex is \(regex)")

        guard !matched.isEmpty else {
            logger.trace(for: Self.self, message: "Empty file in: \(all) using the regex")
            throw SecurityError.emptyFile
        }

        logger.debug(for: Self.self, message: "⚙ Profiles :")
        matched.forEach { logger.debug(for: Self.self, message: $0.message) }
        return try await materialize(keys: matched, into: directory)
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
        let (_, matched, unmatched) = try await classify(pattern: pattern)
        logger.debug(for: Self.self, message: "⚙ Dry-run certs regex: \(pattern)")
        let local = try await materialize(keys: matched, into: directory)
        return DryRunReport(
            kind: .certificates,
            pattern: pattern,
            matched: matched,
            unmatched: unmatched,
            localFiles: local
        )
    }

    func dryRunProfiles(
        appName: String,
        type: MatchCertType,
        into directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> DryRunReport {
        let pattern = matchRegex.profiles(type: type, appName: appName, teamID: teamID, formats: formats)
        let (_, matched, unmatched) = try await classify(pattern: pattern)
        logger.debug(for: Self.self, message: "⚙ Dry-run profiles regex: \(pattern)")
        let local = try await materialize(keys: matched, into: directory)
        return DryRunReport(
            kind: .profiles,
            pattern: pattern,
            matched: matched,
            unmatched: unmatched,
            localFiles: local
        )
    }

    /// Lists every key in the bucket and partitions it into matched/unmatched against `pattern`.
    private func classify(
        pattern: String
    ) async throws -> (all: [String], matched: [String], unmatched: [String]) {
        let files = try await s3Storage.ls(key: "")
        var matched: [String] = []
        var unmatched: [String] = []
        for file in files {
            if file.range(of: pattern, options: .regularExpression) != nil {
                matched.append(file)
            } else {
                unmatched.append(file)
            }
        }
        return (files, matched, unmatched)
    }

    /// Downloads `keys` into `directory`, decrypts each, returns the local absolute paths.
    private func materialize(
        keys: [String],
        into directory: AbsolutePath
    ) async throws -> [AbsolutePath] {
        logger.debug(for: Self.self, message: "⚙ Fetching all files...")

        for file in keys {
            try await s3Storage.get(key: file, into: directory.pathString)
        }

        logger.debug(
            for: Self.self,
            message: "⚙ Fetched all files successfully! in \(directory.pathString)"
        )

        let localFilesPath = try keys.compactMap {
            try AbsolutePath(validating: $0, relativeTo: directory)
        }

        logger.debug(for: Self.self, message: "⚙ locale files:")
        localFilesPath.map(\.pathString).forEach {
            logger.debug(for: Self.self, message: $0.message)
        }

        for localFile in localFilesPath {
            try await encryptionService.decrypt(path: localFile, using: password)
        }

        logger.debug(for: Self.self, message: "⚙ Decrypted all files successfully!")
        return localFilesPath
    }
}
