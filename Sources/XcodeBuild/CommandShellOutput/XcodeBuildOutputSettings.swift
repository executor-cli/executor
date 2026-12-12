import ExecutorCore
import Foundation
@preconcurrency import XcbeautifyLib

/// How xcodebuild output is printed and logged (`--renderer`, `--quiet`, `--quieter`, `--log-path`).
public struct XcodeBuildOutputSettings: Sendable, Equatable {
    public enum Renderer: String, CaseIterable, Sendable {
        /// GitHub Actions, Azure DevOps or TeamCity when their environment is detected, the terminal
        /// otherwise.
        case auto
        case terminal
        case gitHubActions = "github-actions"
        case teamCity = "teamcity"
        case azureDevOps = "azure-devops"
    }

    public enum Verbosity: Sendable {
        case all
        /// `--quiet`
        case warningsAndErrors
        /// `--quieter`
        case errors
    }

    public var renderer: Renderer
    public var verbosity: Verbosity
    /// The raw log; `xcbuild.log` in the current directory when `nil`.
    public var logPath: AbsolutePath?

    public init(renderer: Renderer = .auto, verbosity: Verbosity = .all, logPath: AbsolutePath? = nil) {
        self.renderer = renderer
        self.verbosity = verbosity
        self.logPath = logPath
    }

    public static let `default` = XcodeBuildOutputSettings()

    /// Use colors on terminals and GitLab CI unless `NO_COLOR` is set.
    func resolved(
        environment: [String: String],
        isTerminal: Bool
    ) -> (renderer: XcbeautifyLib.Renderer, colored: Bool) {
        let colored = (isTerminal || environment["GITLAB_CI"] == "true") && environment["NO_COLOR"] == nil
        switch renderer {
        case .terminal:
            return (.terminal, colored)
        case .gitHubActions:
            return (.gitHubActions, colored)
        case .teamCity:
            return (.teamcity, colored)
        case .azureDevOps:
            return (.azureDevOpsPipelines, colored)
        case .auto:
            if environment["GITHUB_ACTIONS"] == "true" {
                return (.gitHubActions, colored)
            }
            if environment["TF_BUILD"] != nil {
                return (.azureDevOpsPipelines, colored)
            }
            if environment["TEAMCITY_VERSION"] != nil {
                return (.teamcity, colored)
            }
            return (.terminal, colored)
        }
    }
}
