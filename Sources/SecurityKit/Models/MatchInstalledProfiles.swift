import ExecutorCore
import Foundation

/// Records the outcome of `MatchServices.installProfiles(...)`.
public struct MatchInstalledProfiles: Sendable, Equatable {
    /// Final destination paths under `AbsolutePath.xcodeProfilesDirectory` for every profile
    /// that was moved into place during this invocation.
    public let installed: [AbsolutePath]
    /// Pre-existing files at the destination that were overwritten by the new install.
    public let replaced: [AbsolutePath]

    public init(installed: [AbsolutePath], replaced: [AbsolutePath]) {
        self.installed = installed
        self.replaced = replaced
    }
}
