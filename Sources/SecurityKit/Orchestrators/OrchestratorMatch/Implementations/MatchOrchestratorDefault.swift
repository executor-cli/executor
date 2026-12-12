import Foundation
import LoggingKitWrapper
import Path

struct MatchOrchestratorDefault: OrchestratorMatch {
    private let source: any MatchSource
    private let logger: any LoggerWrapper
    private let matchDryRunPrinter: any MatchDryRunPrinter
    private let openSSLService: any OpenSSLService
    private let profileService: any ProvisioningProfileService
    private let matchService: any MatchServices
    private let keychainService: any KeychainServices

    init(
        source: any MatchSource,
        logger: any LoggerWrapper,
        matchDryRunPrinter: any MatchDryRunPrinter,
        openSSLService: any OpenSSLService,
        profileService: any ProvisioningProfileService,
        matchService: any MatchServices,
        keychainService: any KeychainServices
    ) {
        self.source = source
        self.logger = logger
        self.matchDryRunPrinter = matchDryRunPrinter
        self.openSSLService = openSSLService
        self.profileService = profileService
        self.matchService = matchService
        self.keychainService = keychainService
    }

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
    ) async throws {
        if dryRun {
            try await performDryRun(
                source: source,
                appName: appName,
                shared: shared,
                directory: directory,
                logger: logger,
                platforms: platforms,
                certificateFormats: certificateFormats,
                profileFormats: profileFormats
            )
            return
        }

        let resolvedKeychainPw = try resolveKeychainPassword(keychainArgs: keychainArgs)
        let resolvedP12Password = try resolveP12Password(keychainArgs: keychainArgs)

        do {
            let staging = try makeStagingDirectory(in: directory)
            defer { removeStagedFiles(staging) }
            let certificates = try await fetchCertificates(
                app: appName, type: shared.type, directory: staging, platforms: platforms,
                formats: certificateFormats
            )
            let expected = try await inspectCertificates(certificates, password: resolvedP12Password)
            let profiles = try await fetchProfiles(
                app: appName, type: shared.type, directory: staging, formats: profileFormats
            )
            try validateProfiles(profiles, certificates: expected, appName: appName, shared: shared)

            if let name = keychainArgs.keychain {
                try await createKeychainIfNeeded(
                    name,
                    password: resolvedKeychainPw,
                    logger: logger,
                    folder: nil
                )
            }
            let certsReport = try await importCertificates(
                certificates,
                keychain: keychainArgs.keychain,
                keychainPassword: resolvedKeychainPw,
                p12Password: resolvedP12Password
            )
            let valid = try await readSigningCertificates(in: certsReport.keychain)
            try validateProfiles(
                profiles, certificates: valid.intersection(expected), appName: appName, shared: shared
            )
            let profilesReport = try installProfiles(profiles)
            await printReports(certsReport: certsReport, profilesReport: profilesReport)
        } catch {
            logger.error(
                for: Self.self,
                message: "[match-install] installation failed: \(error.localizedDescription)"
            )
            throw error
        }
    }
}

// MARK: - Staged signing assets

extension MatchOrchestratorDefault {
    private func makeStagingDirectory(in directory: AbsolutePath) throws -> AbsolutePath {
        logger.debug(for: Self.self, message: "[match-install] creating private staging directory")
        let staging = directory.appending(component: "executor-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: staging.path, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]
        )
        logger.debug(for: Self.self, message: "[match-install] created \(staging)")
        return staging
    }

    private func removeStagedFiles(_ directory: AbsolutePath) {
        do {
            logger.debug(for: Self.self, message: "[match-install] removing staged signing assets")
            try FileManager.default.removeItem(at: directory.path)
            logger.debug(for: Self.self, message: "[match-install] removed staged signing assets")
        } catch {
            logger.error(for: Self.self, message: "[match-install] failed to remove \(directory): \(error)")
        }
    }

    private func fetchCertificates(
        app: String,
        type: MatchCertType,
        directory: AbsolutePath,
        platforms: Set<MatchPlatform>,
        formats: Set<CertificateFormat>
    ) async throws -> [AbsolutePath] {
        logger.debug(for: Self.self, message: "[match-install] fetching signing certificates")
        let files = try await source.fetchCertificates(
            appName: app, type: type, into: directory, platforms: platforms, formats: formats
        )
        logger.debug(for: Self.self, message: "[match-install] fetched \(files.count) certificate files")
        return files
    }

    private func inspectCertificates(_ files: [AbsolutePath], password: String) async throws -> Set<Data> {
        logger.debug(for: Self.self, message: "[match-install] inspecting staged signing certificates")
        let hasP12 = files.contains { $0.extension?.lowercased() == "p12" }
        if source.requiresSigningP12, !hasP12 {
            throw SecurityError.missingSigningP12
        }
        var expected = Set<Data>()
        for file in files {
            let der = try await openSSLService.signingCertificate(at: file, password: password)
            if !hasP12 || file.extension?.lowercased() == "p12" {
                expected.insert(der)
            }
        }
        logger.debug(
            for: Self.self,
            message: "[match-install] inspected \(expected.count) signing certificates"
        )
        return expected
    }

    private func fetchProfiles(
        app: String,
        type: MatchCertType,
        directory: AbsolutePath,
        formats: Set<ProvisioningProfileFormat>
    ) async throws -> [ProvisioningProfile] {
        logger.debug(for: Self.self, message: "[match-install] fetching and decoding staged profiles")
        let files = try await source.fetchProfiles(
            appName: app,
            type: type,
            into: directory,
            formats: formats
        )
        var profiles: [ProvisioningProfile] = []
        for path in files {
            try await profiles.append(profileService.decodeProfile(at: path))
        }
        logger.debug(for: Self.self, message: "[match-install] decoded \(profiles.count) profiles")
        return profiles
    }

    private func validateProfiles(
        _ profiles: [ProvisioningProfile], certificates: Set<Data>, appName: String,
        shared: OrchestratorParameter
    ) throws {
        logger.debug(for: Self.self, message: "[match-install] validating signing compatibility")
        try SigningCompatibility.check(
            profiles: profiles,
            signingCertificates: certificates,
            bundleIdentifier: appName,
            teamIdentifier: shared.teamID,
            type: shared.type
        )
        logger.debug(for: Self.self, message: "[match-install] validated \(profiles.count) profiles")
    }

    private func importCertificates(
        _ files: [AbsolutePath], keychain: String?, keychainPassword: String, p12Password: String
    ) async throws -> MatchInstalledCertificates {
        logger.debug(for: Self.self, message: "[match-install] importing staged certificates")
        let report = try await matchService.installCertificates(
            files: files, keychain: keychain, keychainPassword: keychainPassword, p12Password: p12Password
        )
        logger.debug(for: Self.self, message: "[match-install] imported staged certificates")
        return report
    }

    private func readSigningCertificates(in keychain: AbsolutePath) async throws -> Set<Data> {
        logger.debug(for: Self.self, message: "[match-install] reading code-signing identities")
        let valid = try await keychainService.listSigningIdentities(in: keychain).valid
        guard !valid.isEmpty else { throw SecurityError.noValidSigningIdentity }

        let certificates = try await keychainService.certificatesBySHA1(in: keychain)
        let signing = Set(valid.compactMap { certificates[$0.hash.uppercased()] })
        logger.debug(for: Self.self, message: "[match-install] found \(signing.count) signing certificates")
        return signing
    }

    private func installProfiles(_ profiles: [ProvisioningProfile]) throws -> MatchInstalledProfiles {
        logger.debug(for: Self.self, message: "[match-install] installing validated profiles")
        let report = try matchService.installProfiles(files: profiles.map(\.path))
        logger.debug(for: Self.self, message: "[match-install] installed validated profiles")
        return report
    }
}

// MARK: - Keychain and reporting

extension MatchOrchestratorDefault {
    private func resolveKeychainPassword(keychainArgs: OrchestratorMatchParameters) throws -> String {
        // Pre-validate everything BEFORE any side effects so failure modes are clean
        // and the filesystem isn't left half-baked.
        guard let password = keychainArgs.keychainPassword
            ?? SecurityEnvironmentVariables.keychainPassword else {
            throw SecurityFailure.noMatchPassword()
        }

        return password
    }

    private func resolveP12Password(keychainArgs: OrchestratorMatchParameters) throws -> String {
        guard let password = keychainArgs.p12Password
            ?? SecurityEnvironmentVariables.p12Password else {
            throw SecurityFailure.noP12Password()
        }

        return password
    }

    private func performDryRun(
        source: any MatchSource,
        appName: String,
        shared: OrchestratorParameter,
        directory: AbsolutePath,
        logger: any LoggerWrapper,
        platforms: Set<MatchPlatform>,
        certificateFormats: Set<CertificateFormat>,
        profileFormats: Set<ProvisioningProfileFormat>
    ) async throws {
        logger.info(for: Self.self, message: "Dry-run: auditing profiles".message)
        let profilesReport = try await source.dryRunProfiles(
            appName: appName,
            type: shared.type,
            into: directory,
            formats: profileFormats
        )
        logger.info(for: Self.self, message: "Dry-run: auditing certificates".message)
        let certsReport = try await source.dryRunCertificates(
            appName: appName,
            type: shared.type,
            into: directory,
            platforms: platforms,
            formats: certificateFormats
        )
        matchDryRunPrinter.report(certs: certsReport, profiles: profilesReport)
    }

    /// Creates the build keychain from scratch each run.
    /// - Skips entirely when no `--keychain` is provided (nil).
    /// - Skips delete+recreate when the keychain is the login keychain.
    /// - Deselects from the search list, deletes, then recreates otherwise.
    private func createKeychainIfNeeded(
        _ name: String,
        password: String,
        logger: any LoggerWrapper,
        folder: AbsolutePath?
    ) async throws {
        logger.info(for: Self.self, message: "Setting up keychain: \(name)")

        let alreadyExists = keychainService.exists(name: name)

        if alreadyExists {
            if try keychainService.isDefaultKeychain(name: name) {
                // login keychain — never delete; install certificates into it as-is.
                logger.info(
                    for: Self.self,
                    message: "Keychain \(name) is the default keychain — skipping delete+recreate"
                )
                return
            }
            try await deselectAndDeleteKeychain(name, logger: logger)
        }

        try await keychainService.createKeychain(name: name, using: password)
        logger.info(for: Self.self, message: "Keychain \(name) created")

        try await keychainService.staysUnlockKeychain(name: name, timeout: 3_600)
        logger.info(for: Self.self, message: "Keychain \(name) stays unlocked")

        try await keychainService.setDefaultKeychain(name: name, domain: .user)
        logger.info(for: Self.self, message: "keychain set as default keychain \(name)")

        try await keychainService.unlockKeychain(name: name, using: password)
        logger.info(for: Self.self, message: "Keychain \(name) unlocked")

        try await keychainService.addKeychain(
            name: name,
            into: .user,
            folder: folder
        )
        logger.info(for: Self.self, message: "Keyhcain folder: \(folder?.pathString ?? "nil")")
        logger.info(for: Self.self, message: "Keychain \(name) added to user search list")

        let isUnlocked = try await keychainService.checkKeychainUnlocked(name: name)
        if isUnlocked {
            logger.info(for: Self.self, message: "Keychain \(name) is unlocked")
        } else {
            logger.info(for: Self.self, message: "Keychain \(name) is not unlocked")
        }
    }

    /// Removes the keychain from the user search list (restoring login) then deletes it.
    private func deselectAndDeleteKeychain(
        _ name: String,
        logger: any LoggerWrapper
    ) async throws {
        let rawPaths = try await keychainService.listKeychains(for: .user)

        let targetPath = keychainService.keychainPath(name: name)

        let searchList = rawPaths.compactMap { try? AbsolutePath(validating: $0) }

        if searchList.contains(where: { $0.pathString == targetPath.pathString }) {
            logger.info(
                for: Self.self,
                message: "Keychain \(name) is selected — deselecting before deletion"
            )
            let loginPath = AbsolutePath.keychainsDirectory.appending(component: "login.keychain-db")
            let withoutTarget = searchList.filter { $0.pathString != targetPath.pathString }
            // Ensure login is present after removing the build keychain.
            let restored = withoutTarget.contains(where: { $0.pathString == loginPath.pathString })
                ? withoutTarget
                : [loginPath] + withoutTarget
            try await keychainService.setSearchList(restored, domain: .user)
            logger.info(
                for: Self.self,
                message: "Search list restored to \(restored.count) keychain(s)"
            )
        }

        try await keychainService.deleteKeychain(name: name)
        logger.info(for: Self.self, message: "Keychain \(name) deleted")
    }

    /// Lists the identities in the given keychain for the post-install report.
    /// Returns `.empty` and `failed = true` if the listing fails — a snapshot
    /// failure must not mask a successful install.
    private func snapshotKeychainContents(
        _ keychain: AbsolutePath,
        logger: any LoggerWrapper
    ) async -> (contents: IdentityListing, failed: Bool) {
        do {
            return try await (keychainService.listCertificates(in: keychain), false)
        } catch {
            logger.error(
                for: Self.self,
                message: "Failed to snapshot keychain contents at \(keychain.pathString): \(error.localizedDescription)"
            )
            return (.empty, true)
        }
    }

    private func printReports(
        certsReport: MatchInstalledCertificates,
        profilesReport: MatchInstalledProfiles
    ) async {
        let (keychainContents, snapshotFailed) = await snapshotKeychainContents(
            certsReport.keychain,
            logger: logger
        )

        MatchInstallPrinter.report(
            profiles: profilesReport,
            certificates: certsReport,
            keychainContents: keychainContents,
            keychainSnapshotFailed: snapshotFailed
        )
    }
}
