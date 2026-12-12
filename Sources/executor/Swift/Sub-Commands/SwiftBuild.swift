import ArgumentParser
import ExecutorCore
import LoggingKitWrapper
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
        let verbose = arguments.contains("--verbose")
        let logger = try? LoggerWrapperFactory.makeLoggerKitForCLI(for: "swift-build", verbose: verbose)
        try await SwiftPackage.build(
            parameters: arguments,
            creationLogsPath: creationLogsPath,
            verbose: verbose,
            logger: logger
        )
    }
}
