import CommandLineKit
import ExecutorCore
import Foundation

public protocol SPMCommand: Sendable {
    func dumpPackage(spmPath path: AbsolutePath) async throws -> SwiftPackageModel
}

struct SPMServiceDefault: SPMCommand {
    let fileManager: FileManagerProtocol
    let verbose: Bool

    func dumpPackage(spmPath path: AbsolutePath) async throws -> SwiftPackageModel {
        guard let envPath = fileManager.pathForCLI(withName: "env") else {
            throw SPMDescription.Error.notFoundCLI("env")
        }

        let command = CommandRunner.Command(
            envPath,
            arguments: ["swift", "package", "dump-package"],
            workingDirectory: path.path
        )
        if verbose {
            print(([command.executable] + command.arguments).joined(separator: " "))
        }

        let result = try await CommandRunner.run(command)
        return try CommandOutputHandlerCodable(type: SwiftPackageModel.self).handleOutput(result.stdout)
    }
}
