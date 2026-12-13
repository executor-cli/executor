import CommandLineKit
import ExecutorCore
import Foundation

/// Optional preflight for an exported IPA or PKG.
public protocol AppValidator: Sendable {
    /// Check the exported artifact before submission.
    func validate(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws
}

/// Delivery independent of preflight validation.
public protocol AppTransporter: Sendable {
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
    private let executable: String?

    /// Prefer the standalone Apple CLI when installed, otherwise use Xcode's launcher.
    public init() {
        let standard = "/usr/local/itms/bin/iTMSTransporter"
        self.executable = ProcessInfo.processInfo.environment["ITMS_TRANSPORTER_PATH"]
            ?? (FileManager.default.isExecutableFile(atPath: standard) ? standard : nil)
    }

    init(executable: String?) {
        self.executable = executable
    }

    /// Upload the package.
    public func upload(file: AbsolutePath, auth: XcodeAuth, options: DeployServiceParameters) async throws {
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
            executable ?? "/usr/bin/xcrun",
            arguments: (executable == nil ? ["iTMSTransporter"] : []) + [
                "-m", "upload", "-assetFile", file.pathString,
                "-apiKey", auth.privateKeyID, "-apiIssuer", auth.issuerID
            ],
            workingDirectory: work
        ))
    }
}
