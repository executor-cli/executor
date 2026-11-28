import ArgumentParser
import ExecutorCore
import LoggerKit

@main
struct Executor: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "A Swift command-line tool",
        subcommands: [
            CodeCoverageCommands.self,
            Completion.self,
            DGraph.self,
            Security.self,
            Swift.self,
            Tests.self,
            Version.self,
            Xcode.self,
            XcodeDeploy.self
        ]
    )
}
