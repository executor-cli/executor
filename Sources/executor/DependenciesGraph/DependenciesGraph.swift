import ArgumentParser
import DependenciesGraphCore
import ExecutorCore
import Foundation

struct DGraph: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "dgraph",
        abstract: "Generate a Mermaid diagram of the package dependencies.",
        discussion: "This command reads the dependencies from the Package.swift file and generates a Mermaid diagram. By default, it creates a PackageDependencies.md file in the project root directory. If the --add-to-readme flag is set, it adds the Mermaid diagram to the README.md file instead."
    )

    @Argument(
        help: "Project root directory",
        completion: .file(),
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var path: AbsolutePath?

    @Flag(name: .customLong("add-to-readme"), help: "Add Mermaid diagram to README")
    var isAddToReadme: Bool = false

    @Flag(name: .customLong("include-product"), help: "Include .product(name:package:)")
    var isIncludeProduct: Bool = false

    @Flag(
        name: .customLong("strip-transitive"),
        help: "Strip transitive dependencies to avoid redundant arrows"
    )
    var isStripTransitive: Bool = false

    static let _commandName: String = "dgraph"

    private var fileManager: FileManager {
        FileManager.default
    }

    private var projectPath: AbsolutePath {
        path ?? .currentWorkingDirectory
    }

    mutating func run() async throws {
        if isAddToReadme {
            try addToReadme()
        } else {
            try createPackageDependencies()
        }
    }

    mutating func validate() throws {
        if !URL(fileURLWithPath: projectPath.pathString).hasDirectoryPath {
            throw DependenciesGraphError.notDirectory(path: projectPath.pathString)
        } else if !fileManager.fileExists(atPath: projectPath.pathString) {
            throw DependenciesGraphError.projectNotFound(path: projectPath.pathString)
        } else if !fileManager.fileExists(atPath: projectPath.pathString + "/Package.swift") {
            throw DependenciesGraphError.packageSwiftNotFound(path: projectPath.pathString)
        } else if !fileManager.fileExists(atPath: projectPath.pathString + "/README.md"), isAddToReadme {
            throw DependenciesGraphError.readmeNotFound
        }
    }

    private func addToReadme() throws {
        let mermaid = try createMermaid()
        let readmeTitle = "## Package Dependencies"
        let url = URL(fileURLWithPath: projectPath.pathString).appendingPathComponent("README.md")
        if !fileManager.fileExists(atPath: url.absoluteString) {
            fileManager.createFile(atPath: url.absoluteString, contents: nil)
        }
        guard var readme = try String(data: Data(contentsOf: url), encoding: .utf8) else {
            throw DependenciesGraphError.failedToDecodeReadme
        }

        let removedReadme = ReadmeReader.removeLines(readme, from: "## Package Dependencies")
        readme = removedReadme + readmeTitle + "\n" + mermaid + "\n"
        try readme.write(to: url, atomically: true, encoding: .utf8)
        print("✅ Updated README.md")
    }

    private func createPackageDependencies() throws {
        let mermaid = try createMermaid()
        let url = URL(fileURLWithPath: projectPath.pathString)
            .appendingPathComponent("PackageDependencies.md")
        try mermaid.write(to: url, atomically: true, encoding: .utf8)
        print("✅ Created PackageDependencies.md")
    }

    private func createMermaid() throws -> String {
        print("🚀 Reading dependencies...")
        let reader = DependenciesReader(packageRootDirectoryPath: projectPath.pathString)
        let modules = try reader.readDependencies(isIncludeProduct: isIncludeProduct)
        print("🧜 Creating Mermaid...")
        return MermaidCreator.create(from: modules, stripTransitive: isStripTransitive)
    }
}

enum DependenciesGraphError: LocalizedError {
    case projectNotFound(path: String)
    case packageSwiftNotFound(path: String)
    case notDirectory(path: String)
    case readmeNotFound
    case failedToDecodeReadme

    var errorDescription: String? {
        switch self {
        case let .projectNotFound(path):
            "\(path) could not be found"

        case let .packageSwiftNotFound(path):
            "\(path)/Package.swift could not be found"

        case let .notDirectory(path):
            "\(path) is not a directory"

        case .readmeNotFound:
            "README.md could not be found"

        case .failedToDecodeReadme:
            "Failed to decode README.md"
        }
    }
}
