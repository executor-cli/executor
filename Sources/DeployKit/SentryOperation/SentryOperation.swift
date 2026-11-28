import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation
import Path

/// Environment variables used for Sentry operations.
public enum SentryOperationEnvironmentVariables {
    /// The Sentry authentication token from environment variable `SENTRY_AUTH_TOKEN`.
    public static let sentryAuthToken: String? = ProcessInfo.processInfo.environment["SENTRY_AUTH_TOKEN"]
    /// The Sentry organization ID from environment variable `SENTRY_ORGANIZATION`.
    public static let sentryOrganization: String? = ProcessInfo.processInfo.environment["SENTRY_ORGANIZATION"]
}

public enum SentryOperationError: Error, Sendable {
    case notFoundAuthToken
    case notFoundProjectID
    case notFoundOrganizationID
    case notFoundArchivePath(AbsolutePath)
}

public protocol SentryOperation: Sendable {
    var authToken: String { get }
    var organizationID: String { get }

    func newReleaseOnSentry(
        projectID: String,
        buildNumber: String,
        marketingVersion: String,
        isFinalized: Bool
    ) async throws
    func uploadDSYMsOnSentry(
        projectID: String,
        archivePath: AbsolutePath,
        dryRun: Bool
    ) async throws
    func uploadSourceMaps(
        projectID: String,
        buildNumber: String,
        marketingVersion: String,
        projectPaths: [AbsolutePath]
    ) async throws
    func finalizeReleaseOnSentry(
        projectID: String,
        buildNumber: String,
        marketingVersion: String
    ) async throws
}

public enum SentryOperationFactory: Sendable {
    public static func make(
        projectID: String?,
        authToken: String? = SentryOperationEnvironmentVariables.sentryAuthToken,
        organizationID: String? = SentryOperationEnvironmentVariables.sentryOrganization,
        verbose: Bool = false
    ) throws -> (any SentryOperation)? {
        guard projectID != nil else { return nil }
        guard let authToken else {
            throw SentryOperationError.notFoundAuthToken
        }
        guard let organizationID else {
            throw SentryOperationError.notFoundOrganizationID
        }

        return SentryOperationDefault(
            authToken: authToken,
            organizationID: organizationID,
            verbose: verbose
        )
    }
}

struct SentryOperationDefault: SentryOperation, Sendable {
    let authToken: String
    let organizationID: String

    private let verbose: Bool

    private func defaultArguments(commands: [String], options: [String]) -> [String] {
        var arguments = commands
        arguments += [
            "--auth-token", authToken,
            "--org", organizationID
        ]
        if verbose {
            arguments.append(contentsOf: ["--log-level", "info"])
        }
        arguments += options
        return arguments
    }

    init(
        authToken: String,
        organizationID: String,
        verbose: Bool
    ) {
        self.authToken = authToken
        self.organizationID = organizationID
        self.verbose = verbose
    }

    func newReleaseOnSentry(
        projectID: String,
        buildNumber: String,
        marketingVersion: String,
        isFinalized: Bool
    ) async throws {
        let version = version(buildNumber: buildNumber, marketingVersion: marketingVersion)
        print("Creating new sentry release for \(projectID) with version \(version)...")

        var commands = [
            "releases", "new", version
        ]

        if isFinalized {
            commands.append("--finalize")
        }

        let arguments: [String] = defaultArguments(
            commands: commands,
            options: ["--project", projectID]
        )

        let result = try await sentryCLI(arguments)

        if verbose {
            print(result)
        }

        print("Finished new sentry release for \(projectID) with version \(version)...")
    }

    func uploadDSYMsOnSentry(
        projectID: String,
        archivePath: Path.AbsolutePath,
        dryRun: Bool
    ) async throws {
        guard archivePath.extension == "xcarchive" else {
            throw SentryOperationError.notFoundArchivePath(archivePath)
        }

        let dSYMsPath = archivePath.appending(component: "dSYMs")

        print("Uploading dSYM's... for \(projectID)...")

        if verbose {
            print("dSYM's path:", dSYMsPath)
        }

        var options = [
            "--project", projectID,
            "--type", "dsym",
            "--no-debug"
        ]
        if dryRun {
            options.append("--no-upload")
        }

        options.append(dSYMsPath.pathString)

        let arguments: [String] = defaultArguments(
            commands: ["upload-dif"],
            options: options
        )

        let result = try await sentryCLI(arguments)

        if verbose {
            print(result)
        }

        print("Finished uploading dSYM's... for \(projectID)...")
    }

    func uploadSourceMaps(
        projectID: String,
        buildNumber: String,
        marketingVersion: String,
        projectPaths: [Path.AbsolutePath]
    ) async throws {
        let version = version(buildNumber: buildNumber, marketingVersion: marketingVersion)
        let options: [String] = [
            "--project", projectID
        ] + projectPaths.map(\.pathString)

        let arguments: [String] = defaultArguments(
            commands: [
                "sourcemaps",
                "upload",
                "releases",
                "new",
                version
            ],
            options: options
        )

        let result = try await sentryCLI(arguments)

        if verbose {
            print(result)
        }
    }

    func finalizeReleaseOnSentry(
        projectID: String,
        buildNumber: String,
        marketingVersion: String
    ) async throws {
        let version = version(buildNumber: buildNumber, marketingVersion: marketingVersion)

        let options: [String] = [
            "--project", projectID
        ]

        let arguments = defaultArguments(
            commands: ["releases", "finalize", version],
            options: options
        )

        let result = try await sentryCLI(arguments)

        if verbose {
            print(result)
        }
    }

    private func sentryCLI(_ arguments: [String]) async throws -> String {
        let command = CommandRunner.Command("sentry-cli", arguments: arguments)
        if verbose {
            print(command.commandLine.replacingOccurrences(of: authToken, with: "***"))
        }
        return try await CommandRunner.output(of: command)
    }

    private func version(
        buildNumber: String,
        marketingVersion: String
    ) -> String {
        "\(marketingVersion)+\(buildNumber)"
    }
}
