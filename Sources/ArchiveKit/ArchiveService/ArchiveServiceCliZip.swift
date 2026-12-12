import CommandLineKit
@preconcurrency import ExecutorCore
import Foundation

struct ArchiveServiceCliZip: ArchiveService {
    private let fileManager: FileManagerProtocol

    init(fileManager: FileManagerProtocol = FileManager.default) {
        self.fileManager = fileManager
    }

    func archive(
        _ sources: AbsolutePath,
        into destination: AbsolutePath,
        named: String
    ) async throws {
        let archiveDestination = destination
            .appending(components: named)

        let arguments: [String] = [
            "-c", "-k", "--sequesterRsrc",
            sources.pathString, archiveDestination.pathString
        ]

        guard let zipPath = fileManager.pathForCLI(withName: "ditto") else {
            throw ArchiveError.notFoundCli("ditto")
        }

        let command = CommandRunner.Command(zipPath, arguments: arguments)
        _ = try await CommandRunner.run(command)
    }

    func unarchive(_ source: AbsolutePath, named: String) throws {}
}
