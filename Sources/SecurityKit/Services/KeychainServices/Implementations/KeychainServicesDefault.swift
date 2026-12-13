import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

struct KeychainServicesDefault: KeychainServices, Sendable {
    private let verbose: Bool
    private let logger: any LoggerWrapper
    private let securityCommand: any SecurityCommand
    private let identitiesUseCase: any SecurityIdentitiesUseCase
    private let keychainsDirectory: AbsolutePath
    private let profilesDirectory: AbsolutePath
    private let fileManager: any FileManagerProtocol

    init(
        logger: any LoggerWrapper,
        verbose: Bool,
        securityCommand: any SecurityCommand,
        identitiesUseCase: any SecurityIdentitiesUseCase = SecurityIdentitiesUseCaseDefault(),
        keychainsDirectory: AbsolutePath,
        profilesDirectory: AbsolutePath = .xcodeProfilesDirectory,
        fileManager: any FileManagerProtocol = FileManager.default
    ) {
        self.logger = logger
        self.verbose = verbose
        self.securityCommand = securityCommand
        self.identitiesUseCase = identitiesUseCase
        self.keychainsDirectory = keychainsDirectory
        self.profilesDirectory = profilesDirectory
        self.fileManager = fileManager
    }

    private func formatKeychain(name: String) -> String {
        "\(name).keychain-db"
    }

    @discardableResult
    func createKeychain(name: String, using password: String) async throws -> AbsolutePath {
        let keychain = formatKeychain(name: name)
        let keychainPath = keychainsDirectory.appending(component: keychain)
        logger.debug(for: Self.self, message: "Creating Keychain \(keychainPath)")

        let arguments = [
            "create-keychain",
            "-p", password,
            keychainPath.pathString
        ]
        let result = try await securityCommand.runSecurityReturnString(using: arguments)

        logger.debug(for: Self.self, message: result.message)
        logger.info(for: Self.self, message: "Created new keychain: \(keychain) at \(keychainPath)")
        return keychainPath
    }

    func unlockKeychain(name: String, using password: String) async throws {
        let keychain = formatKeychain(name: name)
        let keychainPath = keychainsDirectory.appending(component: keychain)
        logger.debug(for: Self.self, message: "Unlocking Keychain \(keychainPath)")

        let arguments = [
            "unlock-keychain",
            "-p", password,
            keychainPath.pathString
        ]

        let result = try await securityCommand.runSecurityReturnString(using: arguments)

        logger.debug(for: Self.self, message: result.message)
        logger.info(for: Self.self, message: "Unlocked Keychain \(keychainPath)")
    }

    func staysUnlockKeychain(name: String, timeout: Int) async throws {
        let keychain = formatKeychain(name: name)
        let keychainPath = keychainsDirectory.appending(component: keychain)
        logger.debug(for: Self.self, message: "Unlocking Keychain \(keychainPath) durring \(timeout) seconds")

        let arguments = [
            "set-keychain-settings",
            "-t", "\(timeout)",
            "-l", "-u", keychainPath.pathString
        ]

        let result = try await securityCommand.runSecurityReturnString(using: arguments)

        logger.debug(for: Self.self, message: result.message)
        logger.info(for: Self.self, message: "Unlocked Keychain \(keychainPath) durring \(timeout) seconds")
    }

    func lockKeychain(name: String) async throws {
        let keychainPath = keychainsDirectory.appending(
            component: formatKeychain(name: name)
        )
        logger.debug(for: Self.self, message: "Locking Keychain \(keychainPath)")

        let arguments = [
            "lock-keychain",
            keychainPath.pathString
        ]

        let result = try await securityCommand.runSecurityReturnString(using: arguments)

        logger.debug(for: Self.self, message: result.message)
        logger.info(for: Self.self, message: "Locked Keychain \(keychainPath)")
    }

    func deleteKeychain(name: String) async throws {
        if try isDefaultKeychain(name: name) {
            throw SecurityError.cannotDeleteDefaultKeychain(name: name)
        }
        let keychainPath = try keychainPath(name: BuildKeychain.name(name))
        try await validateDisposableKeychain(keychainPath, name: name)

        let session = ProfileSession(keychain: keychainPath)
        let hasSession = session.exists
        var deletionFailure: (any Error)?
        // A previous attempt may have removed the keychain but encountered a profile conflict.
        if exists(name: name) {
            do {
                try await removeKeychainFile(keychainPath)
            } catch {
                deletionFailure = error
            }
        }
        // Security may already have removed the entry. Only edit a list that still contains it.
        do {
            try await removeFromSearchList(keychainPath)
        } catch {
            logger.error(for: Self.self, message: "Search-list cleanup failed for \(keychainPath): \(error)")
            deletionFailure = deletionFailure ?? error
        }
        if hasSession {
            do {
                try session.restore(in: profilesDirectory)
            } catch {
                logger.error(
                    for: Self.self,
                    message: "Profile cleanup failed for \(session.marker): \(error)"
                )
                throw deletionFailure ?? error
            }
        }
        if let deletionFailure {
            throw deletionFailure
        }
    }

    private func removeKeychainFile(_ keychainPath: AbsolutePath) async throws {
        logger.debug(for: Self.self, message: "Removing Keychain \(keychainPath)")

        let arguments = [
            "delete-keychain",
            keychainPath.pathString
        ]

        let result = try await securityCommand.runSecurityReturnString(using: arguments)

        logger.debug(for: Self.self, message: result.message)
        logger
            .info(
                for: Self.self,
                message: "Removed keychain at \(keychainPath)"
            )
    }

    func isDefaultKeychain(name: String) throws -> Bool {
        name.lowercased() == .defaultKeychainName
    }

    func listKeychain(
        keychainDomain: KeychainDomain,
        specifiedKeychains: [String]?,
        folder: AbsolutePath?
    ) async throws -> [String] {
        var arguments = [
            "list-keychains",
            "-d", keychainDomain.rawValue
        ]
        if let specifiedKeychains {
            let keychainFolder = folder ?? keychainsDirectory
            let keychains = specifiedKeychains.map {
                keychainFolder.appending(component: formatKeychain(name: $0))
            }
            arguments += ["-s"] + keychains.map(\.pathString)
        }
        logger.debug(for: Self.self, message: "Listing Keychains for domain: \(keychainDomain.rawValue)")
        let result = try await securityCommand.runSecurityReturnStrings(
            using: arguments
        )
        for keychain in result {
            logger.info(for: Self.self, message: "->\(keychain)")
        }
        logger.info(for: Self.self, message: "Listed Keychains for domain: \(keychainDomain.rawValue)")

        return try result.map { try BuildKeychain.parse($0).pathString }
    }

    func defaultKeychain(
        keychainDomain: KeychainDomain,
        specifiedKeychains: [String]?,
        folder: AbsolutePath?
    ) async throws -> AbsolutePath {
        var arguments = [
            "default-keychain",
            "-d", keychainDomain.rawValue
        ]
        if let specifiedKeychains {
            let keychainFolder = folder ?? keychainsDirectory
            let keychains = specifiedKeychains.map {
                keychainFolder.appending(component: formatKeychain(name: $0))
            }
            arguments.append(
                contentsOf: keychains.flatMap { ["-s", $0.pathString] }
            )
        }

        let result = try await securityCommand.runSecurityReturnString(
            using: arguments
        )
        logger.info(for: Self.self, message: "Default Keychains for domain: \(keychainDomain.rawValue)")
        return try BuildKeychain.parse(result)
    }

    func loginKeychain() async throws -> AbsolutePath {
        let output = try await securityCommand.runSecurityReturnString(
            using: ["login-keychain"]
        )
        return try BuildKeychain.parse(output)
    }

    func configuredLoginKeychain() async throws -> AbsolutePath? {
        try await configuredKeychain(.login)
    }

    func configuredUserDefaultKeychain() async throws -> AbsolutePath? {
        try await configuredKeychain(.userDefault)
    }

    private func configuredKeychain(_ preference: KeychainPreference) async throws -> AbsolutePath? {
        logger.debug(for: Self.self, message: "[keychain] checking \(preference) preference")
        let path = try await preference.read(using: securityCommand)
        logger.debug(for: Self.self, message: "[keychain] \(preference) configured: \(path != nil)")
        return path
    }

    func setDefaultKeychain(name: String, domain: KeychainDomain) async throws {
        let keychainPath = keychainsDirectory.appending(
            component: formatKeychain(name: name)
        )

        let arguments = [
            "default-keychain",
            "-d", domain.rawValue,
            "-s", keychainPath.pathString
        ]
        let result = try await securityCommand.runSecurityReturnStrings(
            using: arguments
        )
        logger.info(
            for: Self.self,
            message: "Set Default Keychains path: \(keychainPath.pathString)"
        )
        logger.info(for: Self.self, message: "Set Default Keychains: \(result)")
    }

    func checkKeychainUnlocked(name: String) async throws -> Bool {
        let keychainPath = keychainsDirectory.appending(
            component: formatKeychain(name: name)
        )
        do {
            try await securityCommand.runSecurity(
                using: [
                    "add-generic-password",
                    "-a", NSUserName(),
                    "-s", "test",
                    "-w", "supersecret",
                    keychainPath.pathString
                ]
            )
            try await securityCommand.runSecurity(
                using: [
                    "find-generic-password",
                    "-l", "test",
                    keychainPath.pathString
                ]
            )
            try await securityCommand.runSecurity(
                using: [
                    "delete-generic-password",
                    "-a", NSUserName(),
                    "-s", "test",
                    keychainPath.pathString
                ]
            )
            logger.debug(for: Self.self, message: "test keychain for \(keychainPath.pathString) return true")
            return true
        } catch {
            logger.error(
                for: Self.self,
                message: "The check unlocked for keychain: \(name), failed: \(error.localizedDescription) return false"
            )
            return false
        }
    }

    func keychainPath(name: String) -> AbsolutePath {
        keychainsDirectory.appending(
            component: formatKeychain(name: name)
        )
    }

    func exists(name: String) -> Bool {
        fileManager.fileExists(atPath: keychainPath(name: name).pathString)
    }

    func setKeyPartitionList(
        _ partitionList: [String],
        for keychain: String,
        using password: String
    ) async throws {
        let keychainPath = keychainsDirectory.appending(
            component: formatKeychain(name: keychain)
        )
        logger.debug(for: Self.self, message: "Setting keychain partition")
        let arguments = [
            "set-key-partition-list",
            "-S", partitionList.joined(separator: ","),
            "-s",
            "-k", password,
            keychainPath.pathString
        ]

        try await securityCommand.runSecurity(using: arguments)

        logger.debug(for: Self.self, message: "Seted keychain partition")
    }

    func setKeyPartitionListForAppleTools(
        for keychain: String,
        using password: String
    ) async throws {
        try await setKeyPartitionList(
            ["apple-tool:", "apple:", "codesign:"],
            for: keychain,
            using: password
        )
    }

    func importCertificate(
        file: AbsolutePath,
        into keychain: AbsolutePath,
        password: String,
        applications: [String]
    ) async throws {
        logger.debug(
            for: Self.self,
            message: "Importing cert \(file.pathString) into keychain \(keychain.pathString)"
        )

        var arguments = [
            "import", file.pathString,
            "-k", keychain.pathString
        ]

        if applications.isEmpty {
            arguments += ["-A"]
        } else {
            arguments += applications.flatMap { ["-T", $0] }
        }
        let result = try await securityCommand.runSecurityReturnString(using: arguments)
        logger.debug(for: Self.self, message: result.message)
        logger.debug(
            for: Self.self,
            message: "Imported cert \(file.pathString) into keychain \(keychain.pathString)"
        )
    }

    func importP12(
        file: AbsolutePath,
        into keychain: AbsolutePath,
        p12Password: String,
        applications: [String]
    ) async throws {
        logger.debug(
            for: Self.self,
            message: "Importing .p12 \(file.pathString) into keychain \(keychain.pathString)"
        )
        var arguments = [
            "import", file.pathString,
            "-k", keychain.pathString,
            "-P", p12Password
        ]

        if applications.isEmpty {
            arguments += ["-A"]
        } else {
            arguments += applications.flatMap { ["-T", $0] }
        }

        let result = try await securityCommand.runSecurityReturnString(using: arguments)
        logger.debug(for: Self.self, message: result.message)
        logger.debug(
            for: Self.self,
            message: "Imported .p12 \(file.pathString) into keychain \(keychain.pathString)"
        )
    }

    func deleteCertificateAndIdentity(named commonName: String, from keychain: AbsolutePath) async throws {
        logger.debug(
            for: Self.self,
            message: "Removing existing cert+identity \"\(commonName)\" from \(keychain.pathString)"
        )
        // `security delete-identity` removes the cert + private-key pair from a previous .p12
        // import. `security delete-certificate` removes any leftover standalone cert from a
        // previous .cer import. Both exit non-zero when nothing matches — we swallow that case
        // so the caller can use this as an idempotent pre-import cleanup step.
        await runDeleteCommand(subcommand: "delete-identity", commonName: commonName, keychain: keychain)
        await runDeleteCommand(subcommand: "delete-certificate", commonName: commonName, keychain: keychain)
        logger.info(
            for: Self.self,
            message: "Removed any existing entries for \"\(commonName)\" in \(keychain.pathString)"
        )
    }

    func addKeychain(
        name: String,
        into domain: KeychainDomain,
        folder: AbsolutePath?
    ) async throws {
        guard !name.isEmpty else { throw SecurityFailure.emptyKeychainName() }

        let target = (folder ?? keychainsDirectory).appending(component: formatKeychain(name: name))
        let paths = try await listKeychains(for: domain).map { try AbsolutePath(validating: $0) }
        try await setSearchList(BuildKeychain.prepending(target, to: paths), domain: domain)
    }

    private func runDeleteCommand(
        subcommand: String,
        commonName: String,
        keychain: AbsolutePath
    ) async {
        do {
            let arguments = [
                subcommand,
                "-c", commonName,
                keychain.pathString
            ]
            try await securityCommand.runSecurity(using: arguments)
        } catch {
            // Expected "clean" case when nothing matches — `security` exits non-zero.
            logger.debug(
                for: Self.self,
                message: "security \(subcommand) -c \"\(commonName)\" returned non-zero (likely no match): \(error)"
            )
        }
    }

    func setSearchList(_ keychains: [AbsolutePath], domain: KeychainDomain) async throws {
        logger.debug(
            for: Self.self,
            message: "Setting search list for domain \(domain.rawValue) to \(keychains.count) keychain(s)"
        )
        var arguments: [String] = [
            "list-keychains",
            "-d", domain.rawValue,
            "-s"
        ]
        arguments.append(contentsOf: keychains.map(\.pathString))
        let result = try await securityCommand.runSecurityReturnString(using: arguments)
        logger.debug(for: Self.self, message: result.message)
        logger.info(
            for: Self.self,
            message: "Search list for domain \(domain.rawValue) now contains \(keychains.count) keychain(s)"
        )
    }

    func findCertificate(named name: String, in keychain: AbsolutePath) async -> Bool {
        logger.debug(
            for: Self.self,
            message: "Searching certificate \"\(name)\" on keychain \(keychain.pathString)"
        )
        do {
            let arguments = [
                "find-certificate",
                "-c", name,
                keychain.pathString
            ]
            try await securityCommand.runSecurity(using: arguments)
            logger.debug(for: Self.self, message: "Found certificate \"\(name)\" on keychain")
            return true
        } catch {
            logger.debug(for: Self.self, message: "Certificate \"\(name)\" not found on keychain")
            return false
        }
    }

    func listCertificates(in keychain: AbsolutePath) async throws -> IdentityListing {
        try await identities(in: keychain, policy: "basic")
    }

    func listSigningIdentities(in keychain: AbsolutePath) async throws -> IdentityListing {
        try await identities(in: keychain, policy: "codesigning")
    }

    private func identities(in keychain: AbsolutePath, policy: String) async throws -> IdentityListing {
        logger.debug(
            for: Self.self,
            message: "[keychain] listing \(policy) identities in \(keychain.pathString)"
        )
        // The parser needs both section headers, which -v suppresses.
        let arguments = ["find-identity", "-p", policy, keychain.pathString]
        let result = try await securityCommand.runSecurityReturnString(using: arguments)
        let listing = try identitiesUseCase.parseIdentities(from: result)
        logger.debug(
            for: Self.self,
            message: "[keychain] \(policy) identities: \(listing.matching.count) matching, \(listing.valid.count) valid"
        )
        return listing
    }

    func certificatesBySHA1(in keychain: AbsolutePath) async throws -> [String: Data] {
        logger.debug(for: Self.self, message: "Reading certificates in keychain \(keychain.pathString)")
        let output = try await securityCommand.runSecurityReturnString(
            using: ["find-certificate", "-a", "-Z", "-p", keychain.pathString]
        )
        let certificates = Self.parseCertificatesBySHA1(output)
        logger.debug(
            for: Self.self,
            message: "Read \(certificates.count) certificate(s) in keychain \(keychain.pathString)"
        )
        return certificates
    }

    static func parseCertificatesBySHA1(_ output: String) -> [String: Data] {
        var certificates: [String: Data] = [:]
        var sha1: String?
        var pemBody: [String]?
        for rawLine in output.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("SHA-1 hash:") {
                sha1 = line.dropFirst("SHA-1 hash:".count).trimmingCharacters(in: .whitespaces).uppercased()
            } else if line == "-----BEGIN CERTIFICATE-----" {
                pemBody = []
            } else if line == "-----END CERTIFICATE-----" {
                if let sha1, let body = pemBody, let der = Data(base64Encoded: body.joined()) {
                    certificates[sha1] = der
                }
                sha1 = nil
                pemBody = nil
            } else if pemBody != nil {
                pemBody?.append(line)
            }
        }
        return certificates
    }

    func listKeychains(for domain: KeychainDomain) async throws -> [String] {
        logger.info(for: Self.self, message: "Start listing keychains in domain \(domain.rawValue)")
        let arguments = [
            "list-keychains",
            "-d", domain.rawValue
        ]
        let result = try await securityCommand.runSecurityReturnStrings(using: arguments)
        logger.info(for: Self.self, message: "End listing keychains in domain \(domain.rawValue)")
        logger.debug(for: Self.self, message: "Keychains:")
        result.forEach {
            logger.debug(for: Self.self, message: "--> Keychain: \($0)")
        }
        return try result.map { try BuildKeychain.parse($0).pathString }
    }
}

extension AbsolutePath {
    /// `~/Library/Keychains` — the standard macOS directory that holds `.keychain-db` files.
    public static var keychainsDirectory: AbsolutePath {
        .libraryForCurrentUser.appending(component: "Keychains")
    }

    /// ~/Library/MobileDevice/Provisioning Profiles is the classic location that older Xcode releases and
    /// older build tools expect.
    /// ~/Library/Developer/Xcode/UserData/Provisioning Profiles is the newer location Xcode 16 uses by
    /// default for installed profiles.
    @available(*, deprecated, message: "Use xcodeProfilesDirectory instead")
    public static var profilesDirectory: AbsolutePath {
        .libraryForCurrentUser.appending(component: "MobileDevice")
            .appending(component: "Provisioning Profiles")
    }

    /// `~/Library/Developer/Xcode/UserData/Provisioning Profiles` — the Xcode 16+ default install location.
    public static var xcodeProfilesDirectory: AbsolutePath {
        .libraryForCurrentUser
            .appending(component: "Developer")
            .appending(component: "Xcode")
            .appending(component: "UserData")
            .appending(component: "Provisioning Profiles")
    }
}
