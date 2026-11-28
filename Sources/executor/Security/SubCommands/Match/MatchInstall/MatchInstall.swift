import ArgumentParser

/// Parent `executor security match install` command. Dispatches to a source-specific
/// leaf (`remote-storage` (default) or `apple-developer-api`).
struct MatchInstall: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "install",
        abstract: "Install certificates and provisioning profiles.",
        discussion: "Pick a source: `remote-storage` (default) or `apple-developer-api`.",
        subcommands: [MatchInstallRemoteStorage.self, MatchInstallAppleDeveloperAPI.self],
        defaultSubcommand: MatchInstallRemoteStorage.self
    )
}
