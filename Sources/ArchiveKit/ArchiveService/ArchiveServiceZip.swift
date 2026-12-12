import CommandLineKit
@preconcurrency import ExecutorCore

struct ArchiveServiceZip: ArchiveService {
    func archive(_ source: AbsolutePath, into destination: AbsolutePath, named: String) async throws {
        let archiveDestination = destination
            .appending(components: named)

        let command = CommandRunner.Command(
            "/usr/bin/ditto",
            arguments: ["-c", "-k", "--keepParent", source.pathString, archiveDestination.pathString]
        )
        _ = try await CommandRunner.run(command)
    }

    func unarchive(_ source: Path.AbsolutePath, named: String) throws {}
}
