import ExecutorCore
import Foundation

/// Records the outcome of `MatchServices.installProfiles(...)`.
public struct MatchInstalledProfiles: Sendable, Equatable {
    /// Final destination paths under `AbsolutePath.xcodeProfilesDirectory` for every profile
    /// that was written during this invocation.
    public let installed: [AbsolutePath]
    /// Pre-existing files at the destination that were overwritten by the new install.
    public let replaced: [AbsolutePath]

    public let reused: [AbsolutePath]
    public let installationID: UUID?
    public let journal: AbsolutePath?

    public init(
        installed: [AbsolutePath],
        replaced: [AbsolutePath],
        reused: [AbsolutePath] = [],
        installationID: UUID? = nil,
        journal: AbsolutePath? = nil
    ) {
        self.reused = reused
        self.installationID = installationID
        self.journal = journal
        self.installed = installed
        self.replaced = replaced
    }
}
