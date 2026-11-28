import ArgumentParser
import Foundation
import LoggingKitWrapper
import SwiftPackage

/// The current version of the application.
///
/// The `version = "x.y.z"` literal below is rewritten by `bumpversion.sh` (see releaserc.yml);
/// keep that exact shape. Exposed (internal) so other commands can stamp the version, e.g. in
/// generated comment footers.
enum ExecutorVersion: Sendable {
    static let version = "0.28.5"
}

struct Version: AsyncParsableCommand {
    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    static let configuration = CommandConfiguration(
        commandName: "version",
        abstract: "The tool version number",
        discussion: ""
    )

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
            for: "encrypt",
            verbose: verbose
        )
        logger.debug(for: Self.self, message: ExecutorVersion.version.message)
        print(ExecutorVersion.version)
    }
}
