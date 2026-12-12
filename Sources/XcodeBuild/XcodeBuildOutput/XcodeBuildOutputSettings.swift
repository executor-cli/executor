import ExecutorCore
import Foundation
@preconcurrency import XcbeautifyLib

/// How xcodebuild and docc output is printed and logged.
public struct XcodeBuildOutputSettings: Sendable, Equatable {
    public enum Renderer: String, CaseIterable, Sendable {
        /// GitHub Actions annotations when `GITHUB_ACTIONS` is set, the terminal otherwise (GitLab CI
        /// included).
        case auto
        case terminal
        case gitHubActions = "github-actions"
    }

    public var renderer: Renderer
    /// Print only errors, warnings and test results; the log keeps everything.
    public var quiet: Bool
    /// The unformatted log of both streams; `./xcbuild.log` when `nil`.
    public var logPath: AbsolutePath?

    public init(renderer: Renderer = .auto, quiet: Bool = false, logPath: AbsolutePath? = nil) {
        self.renderer = renderer
        self.quiet = quiet
        self.logPath = logPath
    }

    public static let `default` = XcodeBuildOutputSettings()

    /// GitLab job logs render ANSI colors although stdout is not a terminal there.
    static func isColored(environment: [String: String], isTerminal: Bool) -> Bool {
        (isTerminal || environment["GITLAB_CI"] == "true") && environment["NO_COLOR"] == nil
    }

    func xcbeautifyRenderer(environment: [String: String]) -> XcbeautifyLib.Renderer {
        switch renderer {
        case .terminal: .terminal
        case .gitHubActions: .gitHubActions
        case .auto: environment["GITHUB_ACTIONS"] == "true" ? .gitHubActions : .terminal
        }
    }
}
