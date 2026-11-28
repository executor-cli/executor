import LoggingKitWrapper
import Path

struct MatchOrchestratorDefault: OrchestratorMatch {
    private let source: any MatchSource
    private let logger: any LoggerWrapper
    private let matchDryRunPrinter: any MatchDryRunPrinter
    private let openSSLService: any OpenSSLService
    private let matchService: any MatchServices
    private let keychainService: any KeychainServices

    init(
        source: any MatchSource,
        logger: any LoggerWrapper,
        matchDryRunPrinter: any MatchDryRunPrinter,
        openSSLService: any OpenSSLService,
        matchService: any MatchServices,
        keychainService: any KeychainServices
    ) {
        self.source = source
        self.logger = logger
        self.matchDryRunPrinter = matchDryRunPrinter
        self.openSSLService = openSSLService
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

        let keychainName = keychainArgs.keychain ?? "login.keychain"

        logger.info(for: Self.self, message: "Start creating keychain")
        // `directory` is the `--directory` flag — the destination for fetched
        // certs/profiles (defaults to NSTemporaryDirectory()). It must NOT be
        // used as the keychain folder: `createKeychain` writes the file under
        // `keychainsDirectory` (the factory's `.currentWorkingDirectory`
        // default), so passing a different folder to `addKeychain` registers
        // the search-list entry at a path the file does not exist at.
        try await createKeychainIfNeeded(
            keychainName,
            password: resolvedKeychainPw,
            logger: logger,
            folder: nil
        )

        logger.info(for: Self.self, message: "Start installing certificates")
        let certsReport = try await matchService.installCertificates(
            appName: appName,
            type: shared.type,
            directory: directory,
            keychain: keychainArgs.keychain,
            keychainPassword: resolvedKeychainPw,
            p12Password: resolvedP12Password,
            platforms: platforms,
            formats: certificateFormats
        )

        logger.info(for: Self.self, message: "Start installing profiles")
        let profilesReport = try await matchService.installProfiles(
            appName,
            type: shared.type,
            directory: directory,
            formats: profileFormats
        )

        await printReports(certsReport: certsReport, profilesReport: profilesReport)

        logger.info(for: Self.self, message: "Start setup keychain")
        try await setupKeychain(keychainName, password: resolvedKeychainPw)
    }

    // MARK: - Private steps

    private func setupKeychain(_ name: String, password: String) async throws {
        logger.info(for: Self.self, message: "Set keychain partition")
        try await keychainService.setKeyPartitionList(
            ["apple-tool:", "apple:"],
            for: name,
            using: password
        )
        logger.info(for: Self.self, message: "Set \(name) as default keychain")
        try await keychainService.setDefaultKeychain(
            name: name,
            domain: .user
        )
    }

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
