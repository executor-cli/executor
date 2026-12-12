import ArgumentParser

/// Parent `executor security match profiles` command. Dispatches to a source-specific
/// leaf (`remote-storage` (default), `git` or `apple-developer-api`).
struct MatchProfiles: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "profiles",
        abstract: "Install provisioning profiles.",
        discussion: "Pick a source: `remote-storage` (default), `git` or `apple-developer-api`.",
        subcommands: [
            MatchProfilesStorage<RemoteStorageMatchParameters>.self,
            MatchProfilesStorage<GitMatchParameters>.self,
            MatchProfilesAppleDeveloperAPI.self
        ],
        defaultSubcommand: MatchProfilesStorage<RemoteStorageMatchParameters>.self
    )
}
