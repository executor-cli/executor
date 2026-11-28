import ExecutorCore
import Foundation
import Path
import Testing
@testable import DeployKit

/// Tests for the legacy ``AppleAPITokenOperationDefault`` impl (the `fastlane` credentials source).
/// Override and env-var resolution moved to ``AppleAPITokenOperationAppleDeveloperAPI`` and is
/// covered by ``AppleAPITokenOperationAppleDeveloperAPITests``.
struct AppleAPITokenOperationOverridesTests {
    private static let sampleJSON = """
    {
        "key_id": "JSON_KEY",
        "issuer_id": "JSON_ISSUER",
        "key": "JSON_PEM",
        "duration": 1200,
        "in_house": false
    }
    """

    private static let workingDirectory: AbsolutePath = // swiftlint:disable:next force_try
        try! AbsolutePath(validating: "/tmp/apple-api-token-test")

    @Test
    func loadFastlaneAPIToken_whenFastlaneJSONPresent_loadsFromJSONAndWritesP8() throws {
        // GIVEN
        let fileManager = FileManagerInMemoryStub()
        let fastlanePath = Self.workingDirectory.appending(component: "fastlane.json").pathString
        fileManager.files[fastlanePath] = Self.sampleJSON.data(using: .utf8)

        let operation = AppleAPITokenOperationFactory.make(
            directory: Self.workingDirectory,
            fileManager: fileManager,
            environment: { [:] }
        )

        // WHEN
        let token = try operation.loadFastlaneAPIToken()

        // THEN
        #expect(token.keyID == "JSON_KEY")
        #expect(token.issuerID == "JSON_ISSUER")
        #expect(token.key == "JSON_PEM")
        let writtenP8 = Self.workingDirectory.appending(component: "AuthKey_JSON_KEY.p8").pathString
        #expect(fileManager.createdFiles.first?.path == writtenP8)
    }

    @Test
    func loadFastlaneAPIToken_whenFastlaneAPITokenJSONEnvVarSet_loadsFromEnvVar() throws {
        // GIVEN — no fastlane.json on disk, but FASTLANE_API_TOKEN_JSON env var is set.
        let fileManager = FileManagerInMemoryStub()
        let operation = AppleAPITokenOperationFactory.make(
            directory: Self.workingDirectory,
            fileManager: fileManager,
            environment: { ["FASTLANE_API_TOKEN_JSON": Self.sampleJSON] }
        )

        // WHEN
        let token = try operation.loadFastlaneAPIToken()

        // THEN — the env-var JSON wins because no fastlane.json file exists.
        #expect(token.keyID == "JSON_KEY")
        #expect(token.issuerID == "JSON_ISSUER")
    }

    @Test
    func loadFastlaneAPIToken_whenNothingAvailable_throwsFastlaneFileNotFound() throws {
        // GIVEN — no fastlane.json, no FASTLANE_API_TOKEN_JSON env var. Inject an empty env
        // closure so the test does not leak the runner's real `FASTLANE_API_TOKEN_JSON` value
        // (which would otherwise reach the JSON decoder and fail with `dataCorrupted`).
        let fileManager = FileManagerInMemoryStub()
        let operation = AppleAPITokenOperationFactory.make(
            directory: Self.workingDirectory,
            fileManager: fileManager,
            environment: { [:] }
        )

        // WHEN/THEN
        #expect(throws: AppleAPITokenError.fastlaneFileNotFound) {
            _ = try operation.loadFastlaneAPIToken()
        }
    }
}
