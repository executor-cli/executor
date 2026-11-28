import ArgumentParser
import DeployKit
import Foundation

/// Selects which ``AppleAPITokenOperation`` implementation the CLI uses to load App Store Connect
/// credentials. Exposed as `--credentials-source`.
///
/// - `fastlane` (default): legacy ``AppleAPITokenOperationDefault`` — reads `fastlane.json` (with
///   `FASTLANE_API_TOKEN_JSON` env fallback) and keeps the existing override/env auto-detection so
///   callers that omit the flag are not affected.
/// - `appleDeveloperAPI` (`apple-developer-token`): ``AppleAPITokenOperationAppleDeveloperAPI`` —
///   resolves strictly from the `--issuer-id` / `--private-key-id` / `--private-key` flags first,
///   then from the `APP_STORE_CONNECT_API_KEY_*` (or legacy `APP_STORE_CONNECT_*`) environment
///   variables, and fails if neither yields complete credentials.
enum AppleAPICredentialsSource: String, ExpressibleByArgument, Sendable, CaseIterable {
    case fastlane
    case appleDeveloperAPI = "apple-developer-token"
}

/// Shared `ParsableArguments` group for App Store Connect API credentials.
///
/// Reused by:
/// - `executor security match install apple-developer-api` (and its `certs` / `profiles` siblings)
/// - `executor deploy run`, `executor deploy notarize xcode`, `executor deploy notarize spm`
/// - `executor deploy apple-token resolve` (debug helper)
///
/// Each field is optional. When omitted, ``AppleAPICredentialsResolver`` (SecurityKit) falls back
/// to the GitLab `APP_STORE_CONNECT_API_KEY_*` environment variables, then to the legacy
/// `APP_STORE_CONNECT_*` ones.
struct AppleAPICredentialsOptions: ParsableArguments {
    @Option(
        help: """
        Picks the credentials source. `fastlane` (default) keeps the existing behavior — reads \
        `fastlane.json` (with `FASTLANE_API_TOKEN_JSON` env fallback) and auto-detects overrides. \
        `apple-developer-token` resolves strictly from the `--issuer-id` / `--private-key-id` / \
        `--private-key` flags, then from the `APP_STORE_CONNECT_API_KEY_*` env vars, and fails if \
        neither yields complete credentials.
        """
    )
    var credentialsSource: AppleAPICredentialsSource = .fastlane

    @Option(
        help: """
        App Store Connect API issuer ID override. If empty the cli checks \
        `APP_STORE_CONNECT_API_KEY_ISSUER_ID` (GitLab CI), \
        then `APP_STORE_CONNECT_ISSUER_ID` (legacy).
        """
    )
    var issuerID: String?

    @Option(
        help: """
        App Store Connect API key ID override. If empty the cli checks \
        `APP_STORE_CONNECT_API_KEY_KEY_ID` (GitLab CI), \
        then `APP_STORE_CONNECT_KEY_ID` (legacy).
        """
    )
    var privateKeyID: String?

    @Option(
        help: """
        App Store Connect API private key override. Accepts either raw PEM \
        (starts with `-----BEGIN`) or a base64-encoded PEM; the format is \
        auto-detected. If empty the cli checks `APP_STORE_CONNECT_API_KEY_KEY` \
        (base64-encoded, gated by `APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64`), \
        then `APP_STORE_CONNECT_PRIVATE_KEY` (raw PEM, legacy).
        """
    )
    var privateKey: String?

    /// Bridge into ``AppleAPICredentialOverrides`` for callers that consume the DeployKit factory.
    var asTokenOverrides: AppleAPICredentialOverrides {
        AppleAPICredentialOverrides(
            issuerID: issuerID,
            keyID: privateKeyID,
            privateKey: privateKey
        )
    }
}
