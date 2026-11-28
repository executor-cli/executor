import ArgumentParser
import DestinationDevices
import Path
import XcodeBuild

struct Scheme: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "scheme",
        abstract: "Fetch all scheme names.",
        discussion: "This command will print all scheme names of the specified device type."
    )

    @Argument(
        help: "The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.",
        completion: .file(),
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var path: AbsolutePath?

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    func run() async throws {
        let projectPath = try? XcodeBuildParametersFactory.findProjectPath(path: path)
        let factory = XcodeSchemesFactory.make()
        let workspace = try await factory.all(
            projectPath,
            verbose: verbose
        )
        print(workspace)
    }
}
