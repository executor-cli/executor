import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

struct MatchServicesDefault: MatchServices, Sendable {
    private let keychainService: any KeychainServices
    private let matchSource: any MatchSource
    private let openSSL: any OpenSSLService
    private let verbose: Bool
    private let fileManager: FileManagerProtocol
    private let profilesDirectory: AbsolutePath
    private let logger: any LoggerWrapper

    init(
        keychainService: any KeychainServices,
        matchSource: any MatchSource,
        openSSL: any OpenSSLService,
        fileManager: FileManagerProtocol,
        logger: any LoggerWrapper,
        verbose: Bool,
        profilesDirectory: AbsolutePath = .xcodeProfilesDirectory
    ) {
        self.profilesDirectory = profilesDirectory
        self.keychainService = keychainService
        self.matchSource = matchSource
        self.openSSL = openSSL
        self.verbose = verbose
        self.fileManager = fileManager
        self.logger = logger
    }

    func installProfiles(
        _ appName: String,
        type: MatchCertType,
        directory: Path.AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> MatchInstalledProfiles {
        let localFilesPath = try await matchSource.fetchProfiles(
            appName: appName,
            type: type,
            into: directory,
            formats: formats
        )

        return try installProfiles(files: localFilesPath)
    }

    func installProfiles(files localFilesPath: [AbsolutePath]) throws -> MatchInstalledProfiles {
        let provisioningProfileDirectory = profilesDirectory

        try fileManager
            .createDirectory(
                atPath: provisioningProfileDirectory.pathString,
                withIntermediateDirectories: true,
                attributes: nil
            )

        logger.debug(
            for: Self.self,
            message: "Create folder at \(provisioningProfileDirectory.pathString)"
        )

        var installed: [AbsolutePath] = []
        var replaced: [AbsolutePath] = []

        for profileFile in localFilesPath {
            let destination = provisioningProfileDirectory.appending(component: profileFile.basename)
            let path = destination.pathString
            if fileManager.fileExists(atPath: path) {
                logger.debug(for: Self.self, message: "remove item: \(path)")
                try fileManager.removeItem(atPath: path)
                logger.debug(for: Self.self, message: "removed item: \(path)")
                replaced.append(destination)
            }
            logger.debug(
                for: Self.self,
                message: "Copy file: \(profileFile.basename) at folder at \(provisioningProfileDirectory.pathString)"
            )
            try fileManager.moveItem(
                atPath: profileFile.pathString,
                toPath: path
            )
            logger.debug(
                for: Self.self,
                message: "Copied file: \(profileFile.basename) at folder at \(provisioningProfileDirectory.pathString)"
            )
            installed.append(destination)
        }

        return MatchInstalledProfiles(installed: installed, replaced: replaced)
    }

    func deleteProfiles() throws {
        let profiles = profilesDirectory
        let files = try fileManager.contentsOfDirectory(
            at: profiles.path,
            includingPropertiesForKeys: nil,
            options: []
        )

        logger.debug(for: Self.self, message: "Removing profiles...")

        for file in files {
            logger.debug(for: Self.self, message: "removing \(file.lastPathComponent)")
            try fileManager.removeItem(at: file)
        }

        logger.debug(for: Self.self, message: "Removed all profiles...")
    }

    func installCertificates(
        appName: String?,
        type: MatchCertType,
        directory: Path.AbsolutePath,
        keychain: String?,
        keychainPassword: String,
        p12Password: String?,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> MatchInstalledCertificates {
        let localFilesPath = try await fetchCertificateFiles(
            appName: appName,
            type: type,
            directory: directory,
            platforms: platforms,
            formats: formats
        )
        return try await installCertificates(
            files: localFilesPath,
            keychain: keychain,
            keychainPassword: keychainPassword,
            p12Password: p12Password
        )
    }

    func installCertificates(
        files localFilesPath: [AbsolutePath],
        keychain: String?,
        keychainPassword: String,
        p12Password: String?
    ) async throws -> MatchInstalledCertificates {
        // Sort `.cer` before `.p12` so `.p12` (cert + private key = identity) is the last
        // writer. The two share a Common Name; processing `.p12` last means its identity
        // wins the final keychain state — which is what code signing needs.
        let sortedFiles = localFilesPath.sorted { lhs, rhs in
            let lExt = lhs.extension?.lowercased() ?? ""
            let rExt = rhs.extension?.lowercased() ?? ""
            if lExt == "cer", rExt == "p12" {
                return true
            }
            if lExt == "p12", rExt == "cer" {
                return false
            }
            return lhs.pathString < rhs.pathString
        }
        let keychainPath = try await resolveKeychainPath(keychain: keychain)

        // Keychain-unlock password keeps its historical fallback to `machinePassword`.
        // The `.p12` archive password is a separate concern and must NOT fall back.
        try await unlockTargetKeychain(path: keychainPath, using: keychainPassword)

        var imported: [AbsolutePath] = []
        let skipped: [AbsolutePath] = [] // delete-then-reimport: nothing is ever skipped

        for file in sortedFiles {
            let ext = file.extension?.lowercased() ?? ""
            switch ext {
            case "p12":
                // .p12 archive password is semantically distinct from machinePassword /
                // keychainPassword; bail with a typed error rather than silently falling back.
                guard let p12Password else {
                    logger.error(
                        for: Self.self,
                        message: "[match-install] .p12 file \(file.basename) requires --p12-password (or P12_PASSWORD)"
                    )
                    throw SecurityError.notFoundP12Password
                }

                try await importP12ReplacingExisting(
                    file: file,
                    p12Password: p12Password,
                    into: keychainPath
                )
                imported.append(file)

            case "cer":
                try await importCerReplacingExisting(
                    file: file,
                    into: keychainPath,
                    password: keychainPassword
                )
                imported.append(file)

            default:
                logger.debug(
                    for: Self.self,
                    message: "[match-install] ignoring unsupported file: \(file.pathString)"
                )
            }
        }

        // Open the partition gate for Apple tools so codesign can use the freshly imported
        // private key without prompting "<tool> wants to use the keychain". `-T` at import
        // adds the binary to the ACL but does NOT authorize the partition — the prompt
        // appears on first key access until set-key-partition-list is called.
        // Only relevant when a named build keychain received a .p12 (i.e. a private key).
        if let keychain, imported.contains(where: { $0.extension?.lowercased() == "p12" }) {
            try await applyApplePartitionList(to: keychain, using: keychainPassword)
        }

        return MatchInstalledCertificates(keychain: keychainPath, imported: imported, skipped: skipped)
    }
}

extension MatchServicesDefault {
    // MARK: - Private steps

    private func fetchCertificateFiles(
        appName: String?,
        type: MatchCertType,
        directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> [AbsolutePath] {
        logger.debug(for: Self.self, message: "[match-install] fetching certificates")
        let files = try await matchSource.fetchCertificates(
            appName: appName,
            type: type,
            into: directory,
            platforms: platforms,
            formats: formats
        )
        logger.debug(
            for: Self.self,
            message: "[match-install] fetched \(files.count) file(s) from match source"
        )
        return files
    }

    private func resolveKeychainPath(keychain: String?) async throws -> AbsolutePath {
        if let keychain {
            let path = keychainService.keychainPath(name: keychain)
            logger.debug(for: Self.self, message: "[match-install] target keychain: \(path.pathString)")
            return path
        }
        let path = try await keychainService.defaultKeychain(
            keychainDomain: .user,
            specifiedKeychains: nil,
            folder: nil
        )
        logger.debug(for: Self.self, message: "[match-install] target keychain (default): \(path.pathString)")
        return path
    }

    private func unlockTargetKeychain(path: AbsolutePath, using password: String) async throws {
        logger.debug(for: Self.self, message: "[match-install] unlocking keychain: \(path.pathString)")
        try await keychainService.unlockKeychain(name: path.basenameWithoutExt, using: password)
        logger.debug(for: Self.self, message: "[match-install] keychain unlocked")
    }

    private func applyApplePartitionList(to keychain: String, using password: String) async throws {
        logger.debug(
            for: Self.self,
            message: "[match-install] applying Apple partition list to \"\(keychain)\""
        )
        try await keychainService.setKeyPartitionListForAppleTools(for: keychain, using: password)
        logger.debug(
            for: Self.self,
            message: "[match-install] applied Apple partition list to \"\(keychain)\""
        )
    }

    private func importP12ReplacingExisting(
        file: AbsolutePath,
        p12Password: String,
        into keychainPath: AbsolutePath
    ) async throws {
        // let cn = try extractCommonName(fromP12: file, password: p12Password)
        // logger.debug("[match-install] cleaning existing entries for CN \"\(cn)\"", for: Self.self)
        // try keychainService.deleteCertificateAndIdentity(named: cn, from: keychainPath)
        logger.debug(for: Self.self, message: "[match-install] importing .p12: \(file.basename)")
        try await keychainService.importP12(
            file: file,
            into: keychainPath,
            p12Password: p12Password,
            applications: KeychainFeature.certsDistributionApplications
        )
        logger.debug(for: Self.self, message: "[match-install] imported .p12: \(file.basename)")
    }

    private func importCerReplacingExisting(
        file: AbsolutePath,
        into keychainPath: AbsolutePath,
        password: String
    ) async throws {
        // let cn = try extractCommonName(fromCer: file)
        // logger.debug("[match-install] cleaning existing entries for CN \"\(cn)\"", for: Self.self)
        // try keychainService.deleteCertificateAndIdentity(named: cn, from: keychainPath)
        logger.debug(for: Self.self, message: "[match-install] importing .cer: \(file.basename)")
        try await keychainService.importCertificate(
            file: file,
            into: keychainPath,
            password: password,
            applications: KeychainFeature.certsDistributionApplications
        )
        logger.debug(for: Self.self, message: "[match-install] imported .cer: \(file.basename)")
    }

    // MARK: - Dedup helpers — delegate openssl + NIOSSL pipelines to OpenSSLService.

    private func extractCommonName(fromP12 file: AbsolutePath, password: String) async throws -> String {
        try await openSSL.extractCommonName(fromP12: file, password: password)
    }

    private func extractCommonName(fromCer file: AbsolutePath) async throws -> String {
        try await openSSL.extractCommonName(fromCer: file)
    }
}
