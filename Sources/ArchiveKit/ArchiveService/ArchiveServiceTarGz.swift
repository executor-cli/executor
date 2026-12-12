import CommandLineKit
@preconcurrency import ExecutorCore
import Foundation

struct ArchiveServiceTarGz: ArchiveService {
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
            "-czf",
            archiveDestination.pathString, "-C", sources.pathString, "."
        ]

        guard let zipPath = fileManager.pathForCLI(withName: "tar") else {
            throw ArchiveError.notFoundCli("tar")
        }

        let command = CommandRunner.Command(zipPath, arguments: arguments)
        _ = try await CommandRunner.run(command)
    }

    func unarchive(_ source: AbsolutePath, named: String) throws {}
}

extension ArchiveServiceTarGz {
    var extensionName: String {
        "tar.gz"
    }
}
