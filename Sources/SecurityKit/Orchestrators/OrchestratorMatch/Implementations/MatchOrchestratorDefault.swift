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
        let request = MatchAssetRequest(
            appName: appName,
            type: shared.type,
            platforms: platforms,
            certificateFormats: certificateFormats,
            profileFormats: profileFormats
        )
        if dryRun {
            try await performDryRun(request, into: directory)
            return
        }

        let name = try BuildKeychain.name(keychainArgs.keychain)
        let resolvedKeychainPw = try resolveKeychainPassword(keychainArgs: keychainArgs)
        let resolvedP12Password = try resolveP12Password(keychainArgs: keychainArgs)
        var ownedSearchList: [AbsolutePath]?
        var installationID: UUID?

        do {
            let staging = try makeStagingDirectory(in: directory)
            defer { removeStagedFiles(staging) }
            let assets = try await fetchSigningAssets(request, into: staging)
            let expected = try await inspectCertificates(assets.certificates, password: resolvedP12Password)
            let profiles = try await decodeProfiles(assets.profiles)
            let batch = try ProfileInstallation(profiles)
            try validateProfiles(profiles, certificates: expected, appName: appName, shared: shared)

            let original = try await prepareDedicatedKeychain(name)
            let target = try await createDedicatedKeychain(name, password: resolvedKeychainPw)
            ownedSearchList = original
            try await configureKeychain(name, original: original)
            let certsReport = try await importCertificates(
                assets.certificates,
                keychain: name,
                keychainPassword: resolvedKeychainPw,
                p12Password: resolvedP12Password
            )
            let valid = try await readSigningCertificates(in: certsReport.keychain)
            try validateProfiles(
                profiles, certificates: valid.intersection(expected), appName: appName, shared: shared
            )
            let profilesReport = try installProfiles(batch)
            installationID = profilesReport.installationID
            try await registerKeychain(target, original: original)
            if let installationID {
                logger.debug(for: Self.self, message: "[match-install] recording profile recovery journal")
                try ProfileSession(keychain: target).record(installationID)
                logger.debug(for: Self.self, message: "[match-install] recorded profile recovery journal")
            }
            await printReports(certsReport: certsReport, profilesReport: profilesReport)
        } catch {
            logger.error(
                for: Self.self,
                message: "[match-install] installation failed: \(error.localizedDescription)"
            )
            if let original = ownedSearchList {
                await rollback(name, original: original, installationID: installationID)
            }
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

    private func fetchSigningAssets(
        _ request: MatchAssetRequest,
        into directory: AbsolutePath
    ) async throws -> (certificates: [AbsolutePath], profiles: [AbsolutePath]) {
        logger.debug(for: Self.self, message: "[match-install] fetching signing assets")
        let assets = try await source.fetchSigningAssets(request, into: directory)
        logger.debug(
            for: Self.self,
            message: "[match-install] fetched \(assets.certificates.count) certs and \(assets.profiles.count) profiles"
        )
        return assets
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

    private func decodeProfiles(_ files: [AbsolutePath]) async throws -> [ProvisioningProfile] {
        logger.debug(for: Self.self, message: "[match-install] decoding staged profiles")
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

    private func installProfiles(_ batch: ProfileInstallation) throws -> MatchInstalledProfiles {
        logger.debug(for: Self.self, message: "[match-install] installing validated profiles")
        let report = try matchService.installProfiles(batch: batch)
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
            ?? SecurityEnvironmentVariables.keychainPassword, !password.isEmpty else {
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

    private func performDryRun(_ request: MatchAssetRequest, into directory: AbsolutePath) async throws {
        logger.debug(for: Self.self, message: "[match-install] auditing signing assets")
        let reports = try await source.dryRunSigningAssets(request, into: directory)
        matchDryRunPrinter.report(certs: reports.certificates, profiles: reports.profiles)
        logger.debug(for: Self.self, message: "[match-install] finished auditing signing assets")
    }

    private func prepareDedicatedKeychain(_ name: String) async throws -> [AbsolutePath] {
        logger.debug(for: Self.self, message: "[match-install] checking dedicated keychain destination")
        let path = keychainService.keychainPath(name: name)
        try BuildKeychain.validateDestination(path)
        let current = try await keychainService.defaultKeychain(
            keychainDomain: .user, specifiedKeychains: nil, folder: nil
        )
        guard !BuildKeychain.samePath(path, current) else {
            throw SecurityError.cannotDeleteDefaultKeychain(name: name)
        }

        let paths = try await keychainService.userSearchList()
        logger.debug(for: Self.self, message: "[match-install] captured original user search list")
        let remaining = paths.filter { !BuildKeychain.samePath(path, $0) }
        if keychainService.exists(name: name) || ProfileSession(keychain: path).exists {
            logger.debug(for: Self.self, message: "[match-install] removing previous build keychain \(path)")
            try await keychainService.deleteKeychain(name: name)
            logger.debug(for: Self.self, message: "[match-install] removed previous build keychain")
        }
        return remaining
    }

    private func createDedicatedKeychain(_ name: String, password: String) async throws -> AbsolutePath {
        logger.debug(for: Self.self, message: "[match-install] creating dedicated keychain")
        let target = try await keychainService.createKeychain(name: name, using: password)
        logger.debug(for: Self.self, message: "[match-install] created \(target)")
        return target
    }

    private func configureKeychain(_ name: String, original: [AbsolutePath]) async throws {
        logger.debug(for: Self.self, message: "[match-install] configuring dedicated keychain")
        // Creation may register the new keychain. Defer registration until profiles are installed.
        if try await keychainService.userSearchList() != original {
            try await keychainService.setSearchList(original, domain: .user)
        }
        try await keychainService.staysUnlockKeychain(name: name, timeout: 3_600)
        logger.debug(for: Self.self, message: "[match-install] configured dedicated keychain")
    }

    private func registerKeychain(_ target: AbsolutePath, original: [AbsolutePath]) async throws {
        logger.debug(for: Self.self, message: "[match-install] registering dedicated keychain")
        try await keychainService.registerBuildKeychain(target, original: original)
        logger.debug(for: Self.self, message: "[match-install] verified user search list")
    }

    private func rollback(_ name: String, original: [AbsolutePath], installationID: UUID?) async {
        logger.debug(for: Self.self, message: "[match-install] rolling back signing assets")
        if let installationID {
            do {
                try matchService.restoreProfiles(installationID: installationID)
            } catch {
                logger.error(for: Self.self, message: "[match-install] profile rollback failed: \(error)")
            }
        }
        do {
            try await keychainService.deleteKeychain(name: name)
        } catch {
            logger.error(for: Self.self, message: "[match-install] keychain rollback failed: \(error)")
        }
        do {
            try await keychainService.setSearchList(original, domain: .user)
        } catch {
            logger.error(for: Self.self, message: "[match-install] search list rollback failed: \(error)")
        }
        logger.debug(for: Self.self, message: "[match-install] finished rollback attempts")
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
