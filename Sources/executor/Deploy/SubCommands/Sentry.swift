import ArgumentParser
import CommandLineKit
import DeployKit
import Foundation
import LoggingKitWrapper
import Path

enum Sentry {
    struct SentryOptions: ParsableArguments {
        @Option(
            help: """
            Sentry project ID, if this value is empty, the sentry release will not be created.
            """
        )
        var sentryProjectID: String?

        @Option(
            help: """
            Sentry organization ID.
            If this value is empty, the cli will check if the 'SENTRY_ORGANIZATION' environment variable 
            is available.
            """
        )
        var sentryOrganizationID: String?

        @Option(
            help: """
            Sentry auth token.
            If this value is empty, the cli will check if the 'SENTRY_AUTH_TOKEN' environment variable 
            is available.
            """
        )
        var sentryAuthToken: String?

        func makeOperation(
            logger: (any LoggerWrapper)?,
            verbose: Bool
        ) async throws -> (any SentryOperation)? {
            guard let sentryProjectID,
                  !sentryProjectID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { return nil }

            // Use the same executable lookup as the release and symbol upload commands.
            do {
                _ = try await CommandRunner.run(.init("sentry-cli", arguments: ["--version"]))
            } catch CommandError.executableNotFound {
                let message = "[sentry] sentry-cli not found. Skipping Sentry operations."
                if let logger {
                    logger.info(for: Self.self, message: "\(message)")
                } else {
                    print(message)
                }
                return nil
            }

            return try SentryOperationFactory.make(
                projectID: sentryProjectID,
                authToken: sentryAuthToken ?? SentryOperationEnvironmentVariables.sentryAuthToken,
                organizationID: sentryOrganizationID ?? SentryOperationEnvironmentVariables
                    .sentryOrganization,
                verbose: verbose
            )
        }
    }

    struct Default: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "sentry",
            abstract: "This command will interact with sentry-cli",
            discussion: """
            Install sentry-cli with `brew install sentry-cli`. If it is missing, Executor logs
            an informational message and skips Sentry operations.
            """,
            subcommands: [
                NewVersion.self,
                Finalise.self,
                UploadDSYMs.self
            ]
        )
    }

    private struct NewVersion: LoggedDeployCommand {
        static let configuration = CommandConfiguration(
            commandName: "new",
            abstract: "Create a new build version on sentry."
        )

        @Argument(
            help: "The build number to deploy. This value is used to display the version on the Apple Connect"
        )
        var buildNumber: String

        @Argument(
            help: """
            The marketing version to deploy. This value is used to display the version on the App Store.
            This value can be the tag of the version.
            """
        )
        var tag: String

        @OptionGroup
        var options: SentryOptions

        @Flag(
            help: """
            Finalize the release
            """
        )
        var isFinalized: Bool = false

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false

        func run(logger: (any LoggerWrapper)?) async throws {
            guard let sentryProjectID = options.sentryProjectID else {
                throw SentryOperationError.notFoundProjectID
            }

            let factory = try await options.makeOperation(logger: logger, verbose: verbose)
            try await factory?.newReleaseOnSentry(
                projectID: sentryProjectID,
                buildNumber: buildNumber,
                marketingVersion: tag,
                isFinalized: isFinalized
            )
        }
    }

    private struct Finalise: LoggedDeployCommand {
        static let configuration = CommandConfiguration(
            commandName: "finalise",
            abstract: "Finalize a build version on sentry."
        )

        @Argument(
            help: "The build number to deploy. This value is used to display the version on the Apple Connect"
        )
        var buildNumber: String

        @Argument(
            help: """
            The marketing version to deploy. This value is used to display the version on the App Store.
            This value can be the tag of the version.
            """
        )
        var tag: String

        @OptionGroup
        var options: SentryOptions

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false

        func run(logger: (any LoggerWrapper)?) async throws {
            guard let sentryProjectID = options.sentryProjectID else {
                throw SentryOperationError.notFoundProjectID
            }

            let factory = try await options.makeOperation(logger: logger, verbose: verbose)
            try await factory?.finalizeReleaseOnSentry(
                projectID: sentryProjectID,
                buildNumber: buildNumber,
                marketingVersion: tag
            )
        }
    }

    private struct UploadDSYMs: LoggedDeployCommand {
        static let configuration = CommandConfiguration(
            commandName: "upload-dsyms",
            abstract: "Upload dSYMs to Sentry."
        )

        @Argument(
            help: "The archive path",
            completion: .file(extensions: ["xcarchive"]),
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var archivePath: AbsolutePath

        @OptionGroup
        var options: SentryOptions

        @Flag(
            help: """
            See some additional information
            """
        )
        var dryRun: Bool = false

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false

        func run(logger: (any LoggerWrapper)?) async throws {
            guard let sentryProjectID = options.sentryProjectID else {
                throw SentryOperationError.notFoundProjectID
            }

            let factory = try await options.makeOperation(logger: logger, verbose: verbose)
            try await factory?.uploadDSYMsOnSentry(
                projectID: sentryProjectID,
                archivePath: archivePath,
                dryRun: dryRun
            )
        }
    }
}
