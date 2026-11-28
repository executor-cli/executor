import DestinationDevices
import ExecutorCore
import Foundation

/// https://help.apple.com/asc/appsaltool/
/// https://developer.apple.com/help/app-store-connect/update-your-app/create-a-new-version
struct ITuneTransporterAppleDeveloperAPI: ITuneTransporter, Sendable {
    private let directory: AbsolutePath
    private let verbose: Bool

    init(directory: AbsolutePath, verbose: Bool) {
        self.directory = directory
        self.verbose = verbose
    }

    func altoolUploadApp(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth
    ) async throws {
        print("Starting to upload app...")

        try await AltoolRunner.stream(
            [
                "--upload-app",
                "--apiKey", auth.privateKeyID,
                "--apiIssuer", auth.issuerID,
                "--type", platform.alToolValue,
                "--auth-string", auth.privateKey
            ],
            environment: ["API_PRIVATE_KEYS_DIR": auth.appleAPITokenDirectory.pathString],
            secrets: secrets(of: auth),
            verbose: verbose
        )

        print("Finished uploading app...")
    }

    func altoolValidateApp(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth,
        buildNumber: String,
        marketingVersion: String
    ) async throws {
        print("Starting to validate app...")

        try await AltoolRunner.stream(
            [
                "--validate-app",
                "--apiKey", auth.privateKey,
                "--apiIssuer", auth.issuerID,
                "--type", platform.alToolValue,
                "--auth-string", auth.privateKey,
                "--bundle-version", buildNumber,
                "--bundle-short-version-string", marketingVersion
            ],
            environment: ["API_PRIVATE_KEYS_DIR": auth.appleAPITokenDirectory.pathString],
            secrets: secrets(of: auth),
            verbose: verbose
        )

        print("Finished validating app...")
    }

    func listApplications(
        auth: XcodeAuth
    ) async throws -> ListAppModel {
        try await AltoolRunner.decode(
            [
                "--list-apps",
                "--apiKey", auth.privateKeyID,
                "--apiIssuer", auth.issuerID,
                "--auth-string", auth.privateKey
            ],
            as: ListAppModel.self,
            secrets: secrets(of: auth),
            verbose: verbose
        )
    }

    func altoolListProviders(
        auth: XcodeAuth
    ) async throws -> ListProvider {
        try await AltoolRunner.decode(
            [
                "--list-providers",
                "--apiKey", auth.privateKeyID,
                "--apiIssuer", auth.issuerID,
                "--auth-string", auth.privateKey
            ],
            as: ListProvider.self,
            secrets: secrets(of: auth),
            verbose: verbose
        )
    }

    func uploadHostedContent(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth,
        bundleID: String,
        appleID: String,
        ascPublicID: String,
        buildNumber: String,
        tag: String,
        sku: String
    ) async throws {
        try await AltoolRunner.stream(
            [
                "--upload-package", file.pathString,
                "--type", platform.alToolValue,
                "--apiKey", auth.privateKeyID,
                "--apiIssuer", auth.issuerID,
                "--auth-string", auth.privateKey,
                "--bundle-id", bundleID,
                "--apple-id", appleID,
                "--asc-public-id", ascPublicID,
                "--bundle-version", buildNumber,
                "--bundle-short-version-string", tag,
                "--show-progress",
                "-progress-bar-width", "100"
            ],
            secrets: secrets(of: auth),
            verbose: verbose
        )
    }

    private func secrets(of auth: XcodeAuth) -> [String] {
        [auth.privateKey, auth.privateKeyID]
    }
}
