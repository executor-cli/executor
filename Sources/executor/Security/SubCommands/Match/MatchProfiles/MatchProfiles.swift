import ArgumentParser

/// Parent `executor security match profiles` command. Dispatches to a source-specific
/// leaf (`remote-storage` (default) or `apple-developer-api`).
struct MatchProfiles: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "profiles",
        abstract: "Install provisioning profiles.",
        discussion: "Pick a source: `remote-storage` (default) or `apple-developer-api`.",
        subcommands: [MatchProfilesRemoteStorage.self, MatchProfilesAppleDeveloperAPI.self],
        defaultSubcommand: MatchProfilesRemoteStorage.self
    )
}
