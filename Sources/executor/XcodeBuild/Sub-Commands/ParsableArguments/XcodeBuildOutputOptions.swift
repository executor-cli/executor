import ArgumentParser
import ExecutorCore
import XcodeBuild

/// How xcodebuild / docc output is printed and logged.
struct XcodeBuildOutputOptions: ParsableArguments {
    @Option(
        help: """
        auto (GitHub Actions annotations when detected, terminal otherwise), terminal, github-actions. \
        Colors on a terminal and on GitLab CI, never with NO_COLOR.
        """
    )
    var renderer: XcodeBuildOutputSettings.Renderer = .auto

    @Flag(help: "Print only errors, warnings and test results (the log keeps everything).")
    var quiet: Bool = false

    @Option(
        help: "The unformatted log of stdout and stderr, replaced on each run (default: ./xcbuild.log).",
        completion: .file(),
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var logPath: AbsolutePath?

    var settings: XcodeBuildOutputSettings {
        XcodeBuildOutputSettings(renderer: renderer, quiet: quiet, logPath: logPath)
    }
}

extension XcodeBuildOutputSettings.Renderer: ExpressibleByArgument {}
