import Foundation

/// Resolves ``AppleAPICredentials`` from explicit overrides and environment variables, supporting
/// both the GitLab CI integration variable names (`APP_STORE_CONNECT_API_KEY_*`) and the legacy
/// names (`APP_STORE_CONNECT_*`).
///
/// Each field tries, in order: explicit override → GitLab env var → legacy env var. The first
/// non-empty value wins. If none is set, the matching ``SecurityError`` case is thrown. When the
/// GitLab private-key variable is used, the value is base64-decoded if
/// `APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64` is truthy (or unset — the GitLab integration
/// guarantees `"true"`). The explicit `privateKeyOverride` auto-detects its format: values
/// starting with `-----BEGIN` are treated as raw PEM, otherwise the value is base64-decoded.
public enum AppleAPICredentialsResolver: Sendable {
    public static func resolve(
        issuerIDOverride: String? = nil,
        privateKeyIDOverride: String? = nil,
        privateKeyOverride: String? = nil,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) throws -> AppleAPICredentials {
        let issuerID = try resolveIssuerID(override: issuerIDOverride, env: environment)
        let keyID = try resolveKeyID(override: privateKeyIDOverride, env: environment)
        let privateKey = try resolvePrivateKey(override: privateKeyOverride, env: environment)
        return AppleAPICredentials(issuerID: issuerID, privateKeyID: keyID, privateKey: privateKey)
    }

    private static func resolveIssuerID(override: String?, env: [String: String]) throws -> String {
        if let value = nonEmpty(override) {
            return value
        }
        if let value = nonEmpty(env["APP_STORE_CONNECT_API_KEY_ISSUER_ID"]) {
            return value
        }
        if let value = nonEmpty(env["APP_STORE_CONNECT_ISSUER_ID"]) {
            return value
        }
        throw SecurityError.missingAppStoreConnectIssuerID
    }

    private static func resolveKeyID(override: String?, env: [String: String]) throws -> String {
        if let value = nonEmpty(override) {
            return value
        }
        if let value = nonEmpty(env["APP_STORE_CONNECT_API_KEY_KEY_ID"]) {
            return value
        }
        if let value = nonEmpty(env["APP_STORE_CONNECT_KEY_ID"]) {
            return value
        }
        throw SecurityError.missingAppStoreConnectKeyID
    }

    private static func resolvePrivateKey(override: String?, env: [String: String]) throws -> String {
        if let value = nonEmpty(override) {
            if looksLikePEM(value) {
                return value
            }
            return try decodeBase64PEM(value)
        }

        if let gitlab = nonEmpty(env["APP_STORE_CONNECT_API_KEY_KEY"]) {
            let isBase64 = parseBool(env["APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64"]) ?? true
            guard isBase64 else { return gitlab }

            return try decodeBase64PEM(gitlab)
        }

        if let value = nonEmpty(env["APP_STORE_CONNECT_PRIVATE_KEY"]) {
            return value
        }

        throw SecurityError.missingAppStoreConnectPrivateKey
    }

    private static func looksLikePEM(_ value: String) -> Bool {
        value.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("-----BEGIN")
    }

    private static func decodeBase64PEM(_ value: String) throws -> String {
        guard
            let data = Data(base64Encoded: value, options: .ignoreUnknownCharacters),
            let pem = String(data: data, encoding: .utf8)
        else {
            throw SecurityError.invalidBase64PrivateKey
        }

        return pem
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }

        return value
    }

    private static func parseBool(_ value: String?) -> Bool? {
        guard let value = value?.lowercased() else { return nil }

        switch value {
        case "true", "1", "yes", "y": return true
        case "false", "0", "no", "n": return false
        default: return nil
        }
    }
}
