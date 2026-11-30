import CommandLineKit

/// Runs xcodebuild or docc and prints its output: formatted, logged, and summarized at the end.
protocol XcodeBuildOutput: Sendable {
    /// - Throws: ``XcodeBuildOutputError/failed(exitCode:errors:logPath:)`` when the command fails.
    func run(_ command: CommandRunner.Command, verbose: Bool) async throws
}

enum XcodeBuildOutputFactory {
    /// - Parameter formatting: `false` prints the lines as they are (docc), still logged and summarized.
    static func make(settings: XcodeBuildOutputSettings, formatting: Bool = true) -> any XcodeBuildOutput {
        XcodeBuildOutputDefault(settings: settings, formatting: formatting)
    }
}
