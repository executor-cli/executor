import ArgumentParser
import ExecutorCore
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
        try await SwiftPackage.test(
            parameters: arguments,
            creationLogsPath: creationLogsPath,
            verbose: arguments.contains(where: { $0 == "--verbose" })
        )
    }
}
