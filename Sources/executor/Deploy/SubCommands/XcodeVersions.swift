import ArgumentParser
import DeployKit
import Foundation
import LoggingKitWrapper
import Path

struct XcodeVersions: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "version",
        abstract: "Update the Xcode Project version",
        discussion: "This command will update the Xcode Project version",
        subcommands: [
            NewVersion.self,
            NewMarketingVersion.self
        ]
    )
}

private struct NewVersion: LoggedDeployCommand {
    static let configuration = CommandConfiguration(
        commandName: "new-build-number",
        abstract: "Set the new build number",
        discussion: "This command will set the new build number for the current project."
    )

    @Argument(
        help: ""
    )
    var version: String

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    func run(logger: (any LoggerWrapper)?) async throws {
        let factory = AgvToolOperationFactory.makeOperation(verbose: verbose)
        try await factory.setNewVersion(version)
    }
}

private struct NewMarketingVersion: LoggedDeployCommand {
    static let configuration = CommandConfiguration(
        commandName: "new-marketing-version",
        abstract: "Set the new marketing version",
        discussion: "This command will set the new marketing version for the current project."
    )

    @Argument(
        help: ""
    )
    var version: String

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    func run(logger: (any LoggerWrapper)?) async throws {
        let factory = AgvToolOperationFactory.makeOperation(verbose: verbose)
        try await factory.setNewMarketingVersion(version)
    }
}
