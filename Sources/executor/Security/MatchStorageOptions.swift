import ArgumentParser
import Foundation
import LoggingKitWrapper
import Path
import SecurityKit

/// Source-specific arguments and lifetime. The commands share the same installation logic.
protocol MatchStorageOptions: ParsableArguments {
    static var commandName: String { get }
    static var description: String { get }
    static var dryRunHelp: String { get }

    func withSource(
        shared: SharedMatchParameters, directory: AbsolutePath, logger: any LoggerWrapper, verbose: Bool,
        perform: (any MatchSource, AbsolutePath) async throws -> Void
    ) async throws
}

extension RemoteStorageMatchParameters: MatchStorageOptions {
    static let commandName = "remote-storage"
    static let description = "AWS S3 (default)"
    static let dryRunHelp = "Keep fetched files in --directory for inspection without installing."

    func withSource(
        shared: SharedMatchParameters, directory: AbsolutePath, logger: any LoggerWrapper, verbose: Bool,
        perform: (any MatchSource, AbsolutePath) async throws -> Void
    ) async throws {
        let source = try makeRemoteStorageMatchSource(
            self,
            matchParameters: shared,
            logger: logger,
            verbose: verbose
        )
        try await perform(source, directory)
    }
}

struct GitMatchParameters: MatchStorageOptions {
    static let commandName = "git"
    static let description = "a Git HTTPS repository using MATCH_GIT_ACCESS_TOKEN"
    static let dryRunHelp = "Audit the selected files without installing. Temporary files are removed on exit."

    @Option(help: "HTTPS repository URL without credentials. Defaults to MATCH_GIT_URL.")
    var repository: String?

    @Option(help: "Signing branch. Defaults to MATCH_GIT_BRANCH or main.")
    var branch: String?

    @Option(help: "Name of the environment variable containing the read-only access token.")
    var accessTokenEnv = "MATCH_GIT_ACCESS_TOKEN"

    @Option(help: "Use the same signing layout as the S3 source.")
    var systemType: MatchRegexFactory.MatchRegexType = .optimized

    func withSource(
        shared: SharedMatchParameters, directory: AbsolutePath, logger: any LoggerWrapper, verbose: Bool,
        perform: (any MatchSource, AbsolutePath) async throws -> Void
    ) async throws {
        let env = ProcessInfo.processInfo.environment
        guard let teamID = shared.teamID, !teamID.isEmpty else {
            throw ValidationError("Git Match requires --team-id.")
        }

        try await SecurityKitFactory.withGitMatchSource(
            repository: repository ?? env["MATCH_GIT_URL"] ?? "",
            branch: branch ?? env["MATCH_GIT_BRANCH"] ?? "main",
            accessToken: env[accessTokenEnv] ?? "",
            teamID: teamID,
            directory: directory,
            layout: systemType,
            logger: logger,
            verbose: verbose,
            perform: perform
        )
    }
}
