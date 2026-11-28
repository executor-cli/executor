import ArgumentParser

/// Parent `executor security match certs` command. Dispatches to a source-specific
/// leaf (`remote-storage` (default) or `apple-developer-api`).
struct MatchCerts: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "certs",
        abstract: "Install certificates.",
        discussion: "Pick a source: `remote-storage` (default) or `apple-developer-api`.",
        subcommands: [MatchCertsRemoteStorage.self, MatchCertsAppleDeveloperAPI.self],
        defaultSubcommand: MatchCertsRemoteStorage.self
    )
}
