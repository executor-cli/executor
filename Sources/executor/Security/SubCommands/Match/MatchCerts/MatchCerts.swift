import ArgumentParser

/// Parent `executor security match certs` command. Dispatches to a source-specific
/// leaf (`remote-storage` (default), `git` or `apple-developer-api`).
struct MatchCerts: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "certs",
        abstract: "Install certificates.",
        discussion: "Pick a source: `remote-storage` (default), `git` or `apple-developer-api`.",
        subcommands: [
            MatchCertsStorage<RemoteStorageMatchParameters>.self,
            MatchCertsStorage<GitMatchParameters>.self,
            MatchCertsAppleDeveloperAPI.self
        ],
        defaultSubcommand: MatchCertsStorage<RemoteStorageMatchParameters>.self
    )
}
