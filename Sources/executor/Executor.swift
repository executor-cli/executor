import ArgumentParser
import ExecutorCore
import LoggerKit

@main
struct Executor: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "A Swift command-line tool",
        version: ExecutorVersion.version,
        subcommands: [
            CodeCoverageCommands.self,
            Completion.self,
            DGraph.self,
            Security.self,
            Swift.self,
            Tests.self,
            Xcode.self,
            XcodeDeploy.self
        ]
    )
}
