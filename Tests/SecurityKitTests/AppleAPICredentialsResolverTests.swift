import Foundation
import Testing
@testable import SecurityKit

struct AppleAPICredentialsResolverTests {
    private static let samplePEM = """
    -----BEGIN PRIVATE KEY-----
    MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHkwdwIBAQQg
    -----END PRIVATE KEY-----
    """

    private static var sampleBase64: String {
        Data(samplePEM.utf8).base64EncodedString()
    }

    @Test
    func given_gitlab_env_when_resolve_then_base64_key_is_decoded() throws {
        // GIVEN
        let env = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "gitlab-issuer",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "gitlab-key-id",
            "APP_STORE_CONNECT_API_KEY_KEY": Self.sampleBase64,
            "APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64": "true"
        ]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(environment: env)

        // THEN
        #expect(credentials.issuerID == "gitlab-issuer")
        #expect(credentials.privateKeyID == "gitlab-key-id")
        #expect(credentials.privateKey == Self.samplePEM)
    }

    @Test
    func given_gitlab_env_without_base64_flag_when_resolve_then_defaults_to_decoding() throws {
        // GIVEN
        let env = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "issuer",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "key-id",
            "APP_STORE_CONNECT_API_KEY_KEY": Self.sampleBase64
        ]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(environment: env)

        // THEN
        #expect(credentials.privateKey == Self.samplePEM)
    }

    @Test
    func given_gitlab_env_with_base64_flag_false_when_resolve_then_key_is_passed_through() throws {
        // GIVEN
        let env = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "issuer",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "key-id",
            "APP_STORE_CONNECT_API_KEY_KEY": Self.samplePEM,
            "APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64": "false"
        ]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(environment: env)

        // THEN
        #expect(credentials.privateKey == Self.samplePEM)
    }

    @Test
    func given_legacy_env_when_resolve_then_pem_passed_through() throws {
        // GIVEN
        let env = [
            "APP_STORE_CONNECT_ISSUER_ID": "legacy-issuer",
            "APP_STORE_CONNECT_KEY_ID": "legacy-key-id",
            "APP_STORE_CONNECT_PRIVATE_KEY": Self.samplePEM
        ]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(environment: env)

        // THEN
        #expect(credentials.issuerID == "legacy-issuer")
        #expect(credentials.privateKeyID == "legacy-key-id")
        #expect(credentials.privateKey == Self.samplePEM)
    }

    @Test
    func given_pem_override_when_resolve_then_returned_as_raw_pem() throws {
        // GIVEN
        let env = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "gitlab",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "gitlab",
            "APP_STORE_CONNECT_API_KEY_KEY": Self.sampleBase64
        ]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(
            issuerIDOverride: "cli-issuer",
            privateKeyIDOverride: "cli-key-id",
            privateKeyOverride: Self.samplePEM,
            environment: env
        )

        // THEN
        #expect(credentials.issuerID == "cli-issuer")
        #expect(credentials.privateKeyID == "cli-key-id")
        #expect(credentials.privateKey == Self.samplePEM)
    }

    @Test
    func given_base64_override_when_resolve_then_auto_decoded_to_pem() throws {
        // GIVEN
        let env: [String: String] = [:]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(
            issuerIDOverride: "i",
            privateKeyIDOverride: "k",
            privateKeyOverride: Self.sampleBase64,
            environment: env
        )

        // THEN
        #expect(credentials.privateKey == Self.samplePEM)
    }

    @Test
    func given_invalid_override_when_resolve_then_throws_invalidBase64PrivateKey() throws {
        // GIVEN
        let env: [String: String] = [:]

        // WHEN / THEN
        #expect(throws: SecurityError.invalidBase64PrivateKey) {
            try AppleAPICredentialsResolver.resolve(
                issuerIDOverride: "i",
                privateKeyIDOverride: "k",
                privateKeyOverride: "%%%not-base64-and-not-pem%%%",
                environment: env
            )
        }
    }

    @Test
    func given_both_envs_when_resolve_then_gitlab_takes_precedence() throws {
        // GIVEN
        let env = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "gitlab",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "gitlab",
            "APP_STORE_CONNECT_API_KEY_KEY": Self.sampleBase64,
            "APP_STORE_CONNECT_ISSUER_ID": "legacy",
            "APP_STORE_CONNECT_KEY_ID": "legacy",
            "APP_STORE_CONNECT_PRIVATE_KEY": "legacy-pem"
        ]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(environment: env)

        // THEN
        #expect(credentials.issuerID == "gitlab")
        #expect(credentials.privateKeyID == "gitlab")
        #expect(credentials.privateKey == Self.samplePEM)
    }

    @Test
    func given_missing_issuer_id_when_resolve_then_throws() throws {
        // GIVEN
        let env: [String: String] = [
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "k",
            "APP_STORE_CONNECT_API_KEY_KEY": Self.sampleBase64
        ]

        // WHEN / THEN
        #expect(throws: SecurityError.missingAppStoreConnectIssuerID) {
            try AppleAPICredentialsResolver.resolve(environment: env)
        }
    }

    @Test
    func given_missing_key_id_when_resolve_then_throws() throws {
        // GIVEN
        let env: [String: String] = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "i",
            "APP_STORE_CONNECT_API_KEY_KEY": Self.sampleBase64
        ]

        // WHEN / THEN
        #expect(throws: SecurityError.missingAppStoreConnectKeyID) {
            try AppleAPICredentialsResolver.resolve(environment: env)
        }
    }

    @Test
    func given_missing_private_key_when_resolve_then_throws() throws {
        // GIVEN
        let env: [String: String] = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "i",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "k"
        ]

        // WHEN / THEN
        #expect(throws: SecurityError.missingAppStoreConnectPrivateKey) {
            try AppleAPICredentialsResolver.resolve(environment: env)
        }
    }

    @Test
    func given_invalid_base64_when_resolve_then_throws_invalidBase64PrivateKey() throws {
        // GIVEN
        let env: [String: String] = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "i",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "k",
            "APP_STORE_CONNECT_API_KEY_KEY": "%%%not-base64%%%",
            "APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64": "true"
        ]

        // WHEN / THEN
        #expect(throws: SecurityError.invalidBase64PrivateKey) {
            try AppleAPICredentialsResolver.resolve(environment: env)
        }
    }

    @Test
    func given_empty_string_in_env_when_resolve_then_treated_as_unset() throws {
        // GIVEN
        let env = [
            "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "",
            "APP_STORE_CONNECT_API_KEY_KEY_ID": "",
            "APP_STORE_CONNECT_API_KEY_KEY": "",
            "APP_STORE_CONNECT_ISSUER_ID": "fallback-issuer",
            "APP_STORE_CONNECT_KEY_ID": "fallback-key-id",
            "APP_STORE_CONNECT_PRIVATE_KEY": "fallback-pem"
        ]

        // WHEN
        let credentials = try AppleAPICredentialsResolver.resolve(environment: env)

        // THEN
        #expect(credentials.issuerID == "fallback-issuer")
        #expect(credentials.privateKeyID == "fallback-key-id")
        #expect(credentials.privateKey == "fallback-pem")
    }
}
