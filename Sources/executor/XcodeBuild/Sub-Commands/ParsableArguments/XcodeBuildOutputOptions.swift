import ArgumentParser
import ExecutorCore
import XcodeBuild

/// How xcodebuild / docc output is printed and logged.
struct XcodeBuildOutputOptions: ParsableArguments {
    @Option(
        help: """
        How the output is printed: auto (GitHub Actions, Azure DevOps or TeamCity annotations when detected, \
        the terminal otherwise), terminal, github-actions, teamcity, azure-devops. \
        Colors on a terminal and on GitLab CI, never with NO_COLOR.
        """
    )
    var renderer: XcodeBuildOutputSettings.Renderer = .auto

    @Flag(help: "Print only warnings, errors and test failures (the full output stays in the log).")
    var quiet: Bool = false

    @Flag(help: "Print only errors and test failures (the full output stays in the log).")
    var quieter: Bool = false

    @Option(
        help: "The unformatted log of stdout and stderr, replaced on each run (default: ./xcbuild.log).",
        completion: .file(),
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var logPath: AbsolutePath?

    var settings: XcodeBuildOutputSettings {
        XcodeBuildOutputSettings(
            renderer: renderer,
            verbosity: quieter ? .errors : quiet ? .warningsAndErrors : .all,
            logPath: logPath
        )
    }
}

extension XcodeBuildOutputSettings.Renderer: ExpressibleByArgument {}
