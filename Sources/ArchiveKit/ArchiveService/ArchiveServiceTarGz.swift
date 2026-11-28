import CommandLineKit
@preconcurrency import ExecutorCore
import Foundation

struct ArchiveServiceTarGz: ArchiveService {
    private let verbose: Bool
    private let fileManager: FileManagerProtocol

    init(fileManager: FileManagerProtocol = FileManager.default, verbose: Bool) {
        self.fileManager = fileManager
        self.verbose = verbose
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
        if verbose {
            print(([command.executable] + command.arguments).joined(separator: " "))
        }
        let result = try await CommandOutputHandlerString().handleOutput(CommandRunner.run(command).stdout)

        if verbose {
            print(result)
        }
    }

    func unarchive(_ source: AbsolutePath, named: String) throws {}
}

extension ArchiveServiceTarGz {
    var extensionName: String {
        "tar.gz"
    }
}
