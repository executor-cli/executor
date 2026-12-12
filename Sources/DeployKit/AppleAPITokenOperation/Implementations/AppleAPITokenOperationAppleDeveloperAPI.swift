import ExecutorCore
import Foundation
import Path
import SecurityKit

/// CLI-supplied overrides for the App Store Connect API credentials. Each field is optional and
/// falls back to the matching `APP_STORE_CONNECT_API_KEY_*` (or legacy `APP_STORE_CONNECT_*`)
/// environment variable through ``AppleAPICredentialsResolver``. When all three fields are `nil`
/// (and no env var is set), ``AppleAPITokenOperation`` reverts to the legacy Fastlane JSON path.
public struct AppleAPICredentialOverrides: Sendable {
    public let issuerID: String?
    public let keyID: String?
    public let privateKey: String?

    public init(issuerID: String? = nil, keyID: String? = nil, privateKey: String? = nil) {
        self.issuerID = issuerID
        self.keyID = keyID
        self.privateKey = privateKey
    }

    public static let none = AppleAPICredentialOverrides()

    public var isEmpty: Bool {
        nilOrEmpty(issuerID) && nilOrEmpty(keyID) && nilOrEmpty(privateKey)
    }

    private func nilOrEmpty(_ value: String?) -> Bool {
        guard let value else { return true }

        return value.isEmpty
    }
}

/// Resolves App Store Connect API credentials strictly from CLI overrides and
/// `APP_STORE_CONNECT_API_KEY_*` (or legacy `APP_STORE_CONNECT_*`) environment variables.
///
/// Never reads `fastlane.json` or `FASTLANE_API_TOKEN_JSON`. If the resolver finds no value for any
/// of `issuerID`, `keyID`, or `privateKey`, the underlying ``SecurityError`` from
/// ``AppleAPICredentialsResolver`` is propagated.
///
/// Use this implementation when the caller has explicitly chosen the `apple-developer-token`
/// credentials source. The default ``AppleAPITokenOperationDefault`` is preserved unchanged for
/// the legacy `fastlane` source.
struct AppleAPITokenOperationAppleDeveloperAPI: AppleAPITokenOperation, Sendable {
    private let uploadKey = UploadKey()
    var directory: AbsolutePath {
        uploadKey.directory
    }

    let fileManager: FileManagerProtocol
    let verbose: Bool
    let overrides: AppleAPICredentialOverrides
    let environment: @Sendable () -> [String: String]

    init(
        directory _: AbsolutePath = .currentWorkingDirectory,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false,
        overrides: AppleAPICredentialOverrides = .none,
        environment: @Sendable @escaping () -> [String: String] = { ProcessInfo.processInfo.environment }
    ) {
        self.fileManager = fileManager
        self.verbose = verbose
        self.overrides = overrides
        self.environment = environment
    }

    @discardableResult
    func loadFastlaneAPIToken() throws -> FastlaneAPITokenJSONModel {
        let jsonModel = try resolveAppleAPIToken()
        try uploadKey.write(jsonModel, using: fileManager)
        return jsonModel
    }

    func unloadFastlaneAPIToken() throws {
        try uploadKey.remove(using: fileManager)
    }

    func deleteFastlaneAPITokenFile() throws {
        // Input credentials belong to the caller. Executor never creates fastlane.json.
    }

    func resolveAppleAPIToken() throws -> FastlaneAPITokenJSONModel {
        let credentials = try AppleAPICredentialsResolver.resolve(
            issuerIDOverride: overrides.issuerID,
            privateKeyIDOverride: overrides.keyID,
            privateKeyOverride: overrides.privateKey,
            environment: environment()
        )
        if verbose {
            print(
                "Resolved Apple API credentials from overrides/environment (keyID=\(credentials.privateKeyID))"
            )
        }
        return FastlaneAPITokenJSONModel(
            keyID: credentials.privateKeyID,
            issuerID: credentials.issuerID,
            key: credentials.privateKey,
            duration: 0,
            inHouse: false
        )
    }
}
