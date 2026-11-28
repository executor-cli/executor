import CommandLineKit
@preconcurrency import ExecutorCore

struct ArchiveServiceZip: ArchiveService {
    private let verbose: Bool

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func archive(_ source: AbsolutePath, into destination: AbsolutePath, named: String) async throws {
        let archiveDestination = destination
            .appending(components: named)

        let command = CommandRunner.Command(
            "/usr/bin/ditto",
            arguments: ["-c", "-k", "--keepParent", source.pathString, archiveDestination.pathString]
        )
        if verbose {
            print(([command.executable] + command.arguments).joined(separator: " "))
        }
        let result = try await CommandOutputHandlerString().handleOutput(CommandRunner.run(command).stdout)

        if verbose {
            print(result)
        }
    }

    func unarchive(_ source: Path.AbsolutePath, named: String) throws {}
}
