import Foundation

/// Environment variables used for security operations.
public enum SecurityEnvironmentVariables {
    /// The encryption secret from environment variable `ENCRYPTION_SECRET`.
    public static let encryptionSecret: String? = ProcessInfo.processInfo.environment["ENCRYPTION_SECRET"]
    /// The machine password from environment variable `KEY_PASSWORD`.
    /// Used to unlock the `.p12` private key during `security import`.
    public static let machinePassword: String? = ProcessInfo.processInfo.environment["KEY_PASSWORD"]

    /// The keychain password from environment variable `KEYCHAIN_PASSWORD`.
    /// Used to unlock the keychain (lock state) — typically distinct from `KEY_PASSWORD`,
    /// which protects the `.p12` private key. When unset, callers fall back to `KEY_PASSWORD`.
    public static let keychainPassword: String? = ProcessInfo.processInfo.environment["KEYCHAIN_PASSWORD"]

    /// The App Store Connect API issuer ID from `APP_STORE_CONNECT_API_KEY_ISSUER_ID`
    /// (GitLab Apple App Store integration).
    public static let appStoreConnectAPIKeyIssuerID: String? = ProcessInfo
        .processInfo.environment["APP_STORE_CONNECT_API_KEY_ISSUER_ID"]

    /// The App Store Connect API key ID from `APP_STORE_CONNECT_API_KEY_KEY_ID`
    /// (GitLab Apple App Store integration).
    public static let appStoreConnectAPIKeyKeyID: String? = ProcessInfo
        .processInfo.environment["APP_STORE_CONNECT_API_KEY_KEY_ID"]

    /// The base64-encoded App Store Connect API private key from `APP_STORE_CONNECT_API_KEY_KEY`
    /// (GitLab Apple App Store integration). Decoded by ``AppleAPICredentialsResolver``.
    public static let appStoreConnectAPIKeyKey: String? = ProcessInfo
        .processInfo.environment["APP_STORE_CONNECT_API_KEY_KEY"]

    /// Whether `APP_STORE_CONNECT_API_KEY_KEY` is base64-encoded. The GitLab integration always
    /// sets this to `"true"`; absent means default to `true` for that env var.
    public static let appStoreConnectAPIKeyIsKeyContentBase64: String? = ProcessInfo
        .processInfo.environment["APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64"]

    /// The App Store Connect API issuer ID from environment variable `APP_STORE_CONNECT_ISSUER_ID`.
    @available(
        *,
        deprecated,
        renamed: "appStoreConnectAPIKeyIssuerID",
        message: "Use the GitLab-aligned APP_STORE_CONNECT_API_KEY_ISSUER_ID env var."
    )
    public static let appStoreConnectIssuerID: String? = ProcessInfo
        .processInfo.environment["APP_STORE_CONNECT_ISSUER_ID"]

    /// The App Store Connect API private key ID from environment variable `APP_STORE_CONNECT_KEY_ID`.
    @available(
        *,
        deprecated,
        renamed: "appStoreConnectAPIKeyKeyID",
        message: "Use the GitLab-aligned APP_STORE_CONNECT_API_KEY_KEY_ID env var."
    )
    public static let appStoreConnectKeyID: String? = ProcessInfo
        .processInfo.environment["APP_STORE_CONNECT_KEY_ID"]

    /// The PEM-encoded App Store Connect API private key from environment variable
    /// `APP_STORE_CONNECT_PRIVATE_KEY`.
    @available(
        *,
        deprecated,
        renamed: "appStoreConnectAPIKeyKey",
        message: "Use the GitLab-aligned APP_STORE_CONNECT_API_KEY_KEY env var (base64-encoded)."
    )
    public static let appStoreConnectPrivateKey: String? = ProcessInfo
        .processInfo.environment["APP_STORE_CONNECT_PRIVATE_KEY"]

    /// The machine password from environment variable `KEY_PASSWORD`.
    /// Used to unlock the `.p12` private key during `security import`.
    public static let p12Password: String? = ProcessInfo.processInfo.environment["P12_PASSWORD"]
}
