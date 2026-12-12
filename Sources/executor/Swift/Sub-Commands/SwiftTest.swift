import ArgumentParser
import ExecutorCore
import LoggingKitWrapper
import SwiftPackage

struct SwiftTest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "test",
        abstract: "Test swift code using custom cli.",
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
        let logger = try? LoggerWrapperFactory.makeLoggerKitForCLI(for: "swift-test", verbose: verbose)
        try await SwiftPackage.test(
            parameters: arguments,
            creationLogsPath: creationLogsPath,
            verbose: verbose,
            logger: logger
        )
    }
}
