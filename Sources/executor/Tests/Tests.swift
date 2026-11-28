import ArgumentParser

struct Tests: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "test",
        abstract: "A dedicated tests sub-command tools",
        subcommands: [
            Reportings.self
        ]
    )
}
