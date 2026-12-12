import Foundation

public enum SecurityError: Error, Equatable, Sendable {
    case notFoundEncryptionPassword
    case notFoundMachinePassword
    case notFoundP12Password
    case notFoundCert
    case notFoundP12
    case emptyFile
    case canNotReadNameFromPEM
    case missingAppStoreConnectIssuerID
    case missingAppStoreConnectKeyID
    case missingAppStoreConnectPrivateKey
    case invalidBase64PrivateKey
    case appStoreConnectFetchFailed(reason: String)
    case appleDeveloperAPIUnsupportedOnPlatform
    case invalidBuildKeychain
    case invalidKeychainSearchList
    case keychainNotFound(name: String)
    case cannotDeleteDefaultKeychain(name: String)
    case noopMatchSourceInvoked
    case missingSigningP12
    case invalidSigningAsset(String)
    case missingProvisioningProfiles
    case invalidProfile(name: String, reason: String)
    case noValidSigningIdentity
    case expiredProvisioningProfile(name: String, path: String)
    case provisioningProfileCertificateMismatch(name: String, path: String)
}

extension SecurityError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidBuildKeychain:
            "Specify --keychain with a dedicated name, excluding login, paths and keychain extensions."
        case .invalidKeychainSearchList:
            "Could not safely read or verify the user keychain search list."
        case let .keychainNotFound(name):
            "Keychain \"\(name)\" does not exist. Create it first with `executor security keychain create \(name) --password <pw>`."
        case let .cannotDeleteDefaultKeychain(name):
            "Refusing to delete \"\(name)\" because it is the login keychain. The login keychain stores system credentials shared with the rest of macOS and must never be removed by this tool. Use a separate build keychain (--keychain <name> --keychain-password <pw>) instead."
        case .notFoundMachinePassword:
            "Machine password not set. Provide it via the KEY_PASSWORD environment variable."
        case .notFoundP12Password:
            "P12 password not set. Provide it via the --p12-password flag or the P12_PASSWORD environment variable. Note: the .p12 password is distinct from KEY_PASSWORD / KEYCHAIN_PASSWORD and must be supplied explicitly."
        case .notFoundEncryptionPassword:
            "Encryption secret not set. Provide it via the ENCRYPTION_SECRET environment variable."
        case .noopMatchSourceInvoked:
            "Internal error: a no-op MatchSource fetch method was invoked. This source is reserved for source-agnostic operations (e.g. `delete-profiles`) and must never be asked to fetch or audit artifacts."
        case .notFoundCert:
            "No matching certificates found in remote storage. Check the type, platform and certificate formats."
        case .missingSigningP12:
            "No signing .p12 was fetched. Check the certificate selection and storage layout."
        case let .invalidSigningAsset(file):
            "Invalid signing asset \(file). Check its password, private key, certificate and validity dates."
        case .missingProvisioningProfiles:
            "No provisioning profiles were fetched for this installation."
        case let .invalidProfile(name, reason):
            "Invalid provisioning profile \(name). \(reason)"
        case .noValidSigningIdentity:
            "No valid signing identity in the target keychain after import. Check that the .p12 was fetched (--certificate p12), that its certificate is not expired or revoked, and that the Apple WWDR intermediate certificate is installed."
        case let .expiredProvisioningProfile(name, path):
            "Provisioning profile \"\(name)\" at \(path) is expired. Regenerate it and upload it to the match storage."
        case let .provisioningProfileCertificateMismatch(name, path):
            "Provisioning profile \"\(name)\" at \(path) does not include any certificate with a valid signing identity in the keychain. The profile and the .p12 in the match storage are out of sync: regenerate the profile with the current certificate."
        default:
            nil
        }
    }
}

public struct SecurityFailure: Error, Sendable, Hashable {
    public struct Code: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let code: Code
    public let reason: String
    public let solution: [String]

    public init(code: Code, reason: String, solution: [String]) {
        self.code = code
        self.reason = reason
        self.solution = solution
    }
}

extension SecurityFailure: LocalizedError {
    public var errorDescription: String? {
        reason
    }

    public var recoverySuggestion: String? {
        solution.joined(separator: "\n")
    }
}

extension SecurityFailure: CustomStringConvertible {
    public var description: String {
        "SecurityFailure[\(code.rawValue)]: \(reason)\nSolution:\n\(solution)"
    }
}
