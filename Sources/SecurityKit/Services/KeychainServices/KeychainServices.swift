import Foundation
import Path

public enum KeychainFeature {
    public static let certsDevelopmentApplications: [String] = [
        "/usr/bin/codesign",
        "/usr/bin/security"
    ]

    public static let certsDistributionApplications: [String] = certsDevelopmentApplications + [
        "/usr/bin/productbuild"
    ]
}

public protocol KeychainServices: Sendable {
    @discardableResult
    func createKeychain(name: String, using password: String) async throws -> AbsolutePath
    func unlockKeychain(name: String, using password: String) async throws
    func deleteKeychain(name: String) async throws
    func listKeychain(
        keychainDomain: KeychainDomain,
        specifiedKeychains: [String]?,
        folder: AbsolutePath?
    ) async throws -> [String]
    func lockKeychain(name: String) async throws
    func defaultKeychain(
        keychainDomain: KeychainDomain,
        specifiedKeychains: [String]?,
        folder: AbsolutePath?
    ) async throws -> AbsolutePath
    func checkKeychainUnlocked(name: String) async throws -> Bool
    func keychainPath(name: String) -> AbsolutePath
    /// Returns `true` when `name` is the macOS user login keychain, i.e. when
    /// `name.lowercased() == "login"`. The login keychain stores system-wide user
    /// credentials and must never be deleted or recreated by this tool.
    ///
    /// The check is name-based and deterministic. It does **not** query
    /// `security default-keychain` because that value is mutable — CI pipelines can
    /// silently promote a freshly-created build keychain to the system default, which
    /// would cause legitimate build keychains to be misidentified as protected on
    /// subsequent runs and never cleaned up.
    func isDefaultKeychain(name: String) throws -> Bool
    /// This function is used to not prompt the password when use the private key, for example to export an
    /// ipa or a pkg
    func setKeyPartitionList(
        _ partitionList: [String],
        for keychain: String,
        using password: String
    ) async throws
    func setKeyPartitionListForAppleTools(for keychain: String, using password: String) async throws

    /// Imports a certificate file (.cer/.p12) into a keychain and grants access to `codesign` and
    /// `security` so signing operations can use the private key without password prompts.
    func importCertificate(
        file: AbsolutePath,
        into keychain: AbsolutePath,
        password: String,
        applications: [String]
    ) async throws

    /// Imports a `.p12` archive into a keychain using the **`.p12` private-key password**
    /// (passed to `security import -P`), and grants access to `codesign` and `security` so
    /// signing operations can use the private key without password prompts.
    ///
    /// - Important: this password is the password the `.p12` was exported with, not the
    ///   keychain unlock password. The caller must unlock the target keychain separately
    ///   (e.g. via ``unlockKeychain(name:using:)``) before calling this method.
    func importP12(
        file: AbsolutePath,
        into keychain: AbsolutePath,
        p12Password: String,
        applications: [String]
    ) async throws

    /// Returns `true` when a certificate with the given common name is already present in the given
    /// keychain. Returns `false` when `security find-certificate` reports it missing.
    func findCertificate(named name: String, in keychain: AbsolutePath) async -> Bool

    /// Removes any standalone certificate record AND any identity (cert + private key) matching
    /// `commonName` from `keychain`. Silent on "not found" — intended as an idempotent clean-slate
    /// step before reimporting `.cer` / `.p12` artifacts.
    func deleteCertificateAndIdentity(named commonName: String, from keychain: AbsolutePath) async throws

    /// Returns the code-signing identities present in `keychain`, parsed from
    /// `security find-identity -p basic` — both the broader **Matching identities** block
    /// (everything that physically lives in the keychain) and the **Valid identities only**
    /// subset (trust-validated).
    ///
    /// We deliberately do **not** pass `-v` so callers can see entries that are self-signed
    /// or whose chain is not currently trusted (`CSSMERR_TP_NOT_TRUSTED`) alongside the
    /// signing-ready subset. Returning both blocks in a single `IdentityListing` avoids the
    /// double-counting that a flat `[Identity]` collected from the raw output would cause.
    ///
    /// - Important: the caller must unlock the keychain first (or it must already be unlocked)
    ///   if you want identities that require private-key access; locked keychains may surface
    ///   fewer entries than the on-disk truth.
    func listCertificates(in keychain: AbsolutePath) async throws -> IdentityListing

    /// Includes both sections so callers can distinguish valid code-signing identities.
    func listSigningIdentities(in keychain: AbsolutePath) async throws -> IdentityListing

    /// Every certificate stored in `keychain`, keyed by its upper-case SHA-1 fingerprint
    /// (the same hash ``Identity/hash`` carries), valued by its DER bytes.
    /// Runs `security find-certificate -a -Z -p <keychain>`.
    func certificatesBySHA1(in keychain: AbsolutePath) async throws -> [String: Data]

    /// Replaces the keychain search list for the given domain with the provided paths
    /// (equivalent to `security list-keychains -d <domain> -s <path...>`). The previous list
    /// is overwritten; capture it first via `listKeychain(keychainDomain:)` if you intend to
    /// restore it later.
    func setSearchList(_ keychains: [AbsolutePath], domain: KeychainDomain) async throws

    /// Returns `true` when `~/Library/Keychains/<name>.keychain-db` exists on disk. Useful
    /// for failing fast when a caller refers to a keychain that has not been created yet.
    func exists(name: String) -> Bool

    func staysUnlockKeychain(name: String, timeout: Int) async throws

    func setDefaultKeychain(name: String, domain: KeychainDomain) async throws

    /// Read the configured login keychain, which can differ from the user default.
    func loginKeychain() async throws -> AbsolutePath

    /// The login keychain to protect, if configured on this account.
    func configuredLoginKeychain() async throws -> AbsolutePath?

    /// The user default to protect, if configured on this account.
    func configuredUserDefaultKeychain() async throws -> AbsolutePath?

    func addKeychain(
        name: String,
        into domain: KeychainDomain,
        folder: AbsolutePath?
    ) async throws

    func listKeychains(for domain: KeychainDomain) async throws -> [String]
}

extension KeychainServices {
    /// Preserve strict login lookup for services that cannot confirm a missing preference.
    public func configuredLoginKeychain() async throws -> AbsolutePath? {
        try await loginKeychain()
    }

    /// Preserve strict default lookup for services that cannot confirm a missing preference.
    public func configuredUserDefaultKeychain() async throws -> AbsolutePath? {
        try await defaultKeychain(keychainDomain: .user, specifiedKeychains: nil, folder: nil)
    }
}

public enum KeychainDomain: String, Sendable {
    case user
    case system
    case common
    case dynamic
}

extension String {
    public static let defaultKeychainName: String = "login"
}
