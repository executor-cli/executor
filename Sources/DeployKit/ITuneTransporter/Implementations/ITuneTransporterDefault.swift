import DestinationDevices
import ExecutorCore
import Foundation

/// https://help.apple.com/asc/appsaltool/
/// https://developer.apple.com/help/app-store-connect/update-your-app/create-a-new-version
struct ITuneTransporterDefault: ITuneTransporter, Sendable {
    private let directory: AbsolutePath
    private let verbose: Bool

    private let validationRetries: UInt

    init(directory: AbsolutePath, verbose: Bool, validationRetries: UInt = 0) {
        self.validationRetries = validationRetries
        self.directory = directory
        self.verbose = verbose
    }

    func altoolUploadApp(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth
    ) async throws {
        try await AltoolRunner.stream(
            [
                "--upload-app",
                "--apiKey", auth.privateKeyID,
                "--apiIssuer", auth.issuerID,
                "--type", platform.alToolValue,
                "--file", file.pathString
            ],
            environment: ["API_PRIVATE_KEYS_DIR": auth.appleAPITokenDirectory.pathString],
            secrets: secrets(of: auth),
            verbose: verbose
        )
    }

    func altoolValidateApp(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth,
        buildNumber: String,
        marketingVersion: String
    ) async throws {
        try await AltoolRunner.stream(
            [
                "--validate-app",
                "--apiKey", auth.privateKeyID,
                "--apiIssuer", auth.issuerID,
                "--type", platform.alToolValue,
                "--file", file.pathString,
                "--bundle-version", buildNumber,
                "--bundle-short-version-string", marketingVersion
            ],
            environment: ["API_PRIVATE_KEYS_DIR": auth.appleAPITokenDirectory.pathString],
            secrets: secrets(of: auth),
            verbose: verbose,
            validationRetries: validationRetries
        )
    }

    func listApplications(
        auth: XcodeAuth
    ) async throws -> ListAppModel {
        try await AltoolRunner.decode(
            [
                "--list-apps",
                "--apiKey", auth.privateKeyID,
                "--apiIssuer", auth.issuerID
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
                "--apiKey", auth.privateKey,
                "--apiIssuer", auth.issuerID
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
                "--apiKey", auth.privateKey,
                "--apiIssuer", auth.issuerID,
                "--bundle-id", bundleID,
                "--apple-id", appleID,
                "--asc-public-id", ascPublicID,
                "--bundle-version", buildNumber,
                "--bundle-short-version-string", tag,
                "--show-progress",
                "-progress-bar-width", "100"
            ],
            environment: ["API_PRIVATE_KEYS_DIR": auth.appleAPITokenDirectory.pathString],
            secrets: secrets(of: auth),
            verbose: verbose
        )
    }

    private func secrets(of auth: XcodeAuth) -> [String] {
        [auth.privateKey, auth.privateKeyID, auth.issuerID]
    }
}
