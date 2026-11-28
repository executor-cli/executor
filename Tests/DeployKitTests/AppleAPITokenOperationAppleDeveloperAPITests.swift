import ExecutorCore
import Foundation
import Path
import Testing
@testable import DeployKit

struct AppleAPITokenOperationAppleDeveloperAPITests {
    private static let samplePEM = """
    -----BEGIN PRIVATE KEY-----
    MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHkwdwIBAQQg
    -----END PRIVATE KEY-----
    """

    private static let workingDirectory: AbsolutePath = // swiftlint:disable:next force_try
        try! AbsolutePath(validating: "/tmp/apple-api-token-test")

    @Test
    func appleDeveloperAPI_whenOverridesAllSet_resolvesAndWritesP8() throws {
        // GIVEN
        let fileManager = FileManagerInMemoryStub()
        let operation = AppleAPITokenOperationAppleDeveloperAPI(
            directory: Self.workingDirectory,
            fileManager: fileManager,
            overrides: AppleAPICredentialOverrides(
                issuerID: "override-issuer",
                keyID: "override-key",
                privateKey: Self.samplePEM
            ),
            environment: { [:] }
        )

        // WHEN
        let token = try operation.loadFastlaneAPIToken()

        // THEN
        #expect(token.keyID == "override-key")
        #expect(token.issuerID == "override-issuer")
        #expect(token.key == Self.samplePEM)
        #expect(fileManager.createdFiles.count == 1)
        let createdPath = Self.workingDirectory.appending(component: "AuthKey_override-key.p8").pathString
        #expect(fileManager.createdFiles.first?.path == createdPath)
        #expect(fileManager.createdFiles.first?.contents == Self.samplePEM.data(using: .utf8))
    }

    @Test
    func appleDeveloperAPI_whenOnlyEnvVarsSet_resolvesFromEnv() throws {
        // GIVEN
        let fileManager = FileManagerInMemoryStub()
        let base64PEM = Data(Self.samplePEM.utf8).base64EncodedString()
        let operation = AppleAPITokenOperationAppleDeveloperAPI(
            directory: Self.workingDirectory,
            fileManager: fileManager,
            environment: {
                [
                    "APP_STORE_CONNECT_API_KEY_ISSUER_ID": "env-issuer",
                    "APP_STORE_CONNECT_API_KEY_KEY_ID": "env-key",
                    "APP_STORE_CONNECT_API_KEY_KEY": base64PEM,
                    "APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64": "true"
                ]
            }
        )

        // WHEN
        let token = try operation.loadFastlaneAPIToken()

        // THEN
        #expect(token.keyID == "env-key")
        #expect(token.issuerID == "env-issuer")
        #expect(token.key == Self.samplePEM)
    }

    @Test
    func appleDeveloperAPI_whenNothingAvailable_throws() throws {
        // GIVEN
        let fileManager = FileManagerInMemoryStub()
        let operation = AppleAPITokenOperationAppleDeveloperAPI(
            directory: Self.workingDirectory,
            fileManager: fileManager,
            environment: { [:] }
        )

        // WHEN/THEN — propagates SecurityError.missingAppStoreConnect* from the resolver
        #expect(throws: (any Error).self) {
            _ = try operation.loadFastlaneAPIToken()
        }
    }
}
