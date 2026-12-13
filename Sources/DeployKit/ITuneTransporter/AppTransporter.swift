import CommandLineKit
import ExecutorCore
import Foundation

/// App Store operations independent of the credential source and command-line tool.
public protocol AppTransporter: Sendable {
    /// Check the exported artifact before submission.
    func validate(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws

    /// Submit the exported artifact to App Store Connect.
    func upload(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws
}

extension ITuneTransporter {
    /// Validate with altool using the requested build and marketing versions.
    public func validate(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws {
        try await altoolValidateApp(
            file: file,
            platform: options.platform,
            auth: auth,
            buildNumber: options.buildNumber,
            marketingVersion: options.tag
        )
    }

    /// Upload with altool.
    public func upload(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws {
        try await altoolUploadApp(file: file, platform: options.platform, auth: auth)
    }
}

/// App Store delivery through Apple's Transporter CLI.
public struct ITMSTransporter: AppTransporter {
    /// Use the Transporter launcher provided by Xcode.
    public init() {}

    /// Verify the package without uploading it.
    public func validate(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws {
        try await run("verify", file: file, auth: auth)
    }

    /// Upload the package.
    public func upload(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws {
        try await run("upload", file: file, auth: auth)
    }

    private func run(_ mode: String, file: AbsolutePath, auth: XcodeAuth) async throws {
        // Transporter searches ./private_keys first. Keep the key in its existing private session.
        let work = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(
            at: work, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700]
        )
        defer { try? FileManager.default.removeItem(at: work) }
        try FileManager.default.createSymbolicLink(
            at: work.appendingPathComponent("private_keys"),
            withDestinationURL: auth.appleAPITokenDirectory.path
        )
        _ = try await CommandRunner.run(.init(
            "/usr/bin/xcrun",
            arguments: [
                "iTMSTransporter", "-m", mode, "-assetFile", file.pathString,
                "-apiKey", auth.privateKeyID, "-apiIssuer", auth.issuerID
            ],
            workingDirectory: work
        ))
    }
}
