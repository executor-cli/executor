import ArgumentParser

struct Match: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "match",
        abstract: "A subcommand to install a provisioning and certificate.",
        discussion: "",
        subcommands: [
            MatchCerts.self,
            MatchProfiles.self,
            MatchInstall.self,
            MatchDeleteProfiles.self
        ]
    )
}
