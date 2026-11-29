import ArgumentParser
import ExecutorCore
import SwiftPackage

struct SwiftBuild: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "build",
        abstract: "Build a swift package (arguments are passed to `swift build`).",
        discussion: ""
    )

    @Argument(parsing: .captureForPassthrough)
    var arguments: [String] = []

    @Option(
        help: """
        The path where the log file will be created.
        """,
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var creationLogsPath: AbsolutePath?

    func run() async throws {
        try await SwiftPackage.build(
            parameters: arguments,
            creationLogsPath: creationLogsPath,
            verbose: arguments.contains(where: { $0 == "--verbose" })
        )
    }
}
