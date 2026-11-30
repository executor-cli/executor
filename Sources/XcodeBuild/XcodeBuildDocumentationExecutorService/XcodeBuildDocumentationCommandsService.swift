import CommandLineKit
import ExecutorCore
import Foundation

public protocol XcodeBuildDocumentationExecutorService: Sendable {
    func generateDoccArchives(arguments: [String], environments: [String: String]) async throws
    func docc(arguments: [String]) async throws
    func doccPath() async throws -> String
}

struct XcodeBuildDocumentationExecutorServiceDefault: XcodeBuildDocumentationExecutorService {
    private let verbose: Bool
    private let fileManager: FileManagerProtocol

    init(verbose: Bool, fileManager: FileManagerProtocol) {
        self.verbose = verbose
        self.fileManager = fileManager
    }

    func generateDoccArchives(arguments: [String], environments: [String: String] = [:]) async throws {
        guard let xcrunPath = fileManager.pathForCLI(withName: "xcrun") else {
            return
        }

        try await XcodeBuildOutputFactory.make(settings: .default).run(
            .init(xcrunPath, arguments: arguments, environment: environments),
            verbose: verbose
        )
    }

    func docc(arguments: [String]) async throws {
        let doccPath = try await doccPath()
        try await XcodeBuildOutputFactory.make(settings: .default, formatting: false).run(
            .init(doccPath, arguments: arguments),
            verbose: verbose
        )
    }

    func doccPath() async throws -> String {
        guard let xcrunPath = fileManager.pathForCLI(withName: "xcrun") else {
            throw BuildInputParserError.notFoundXCRunPath
        }

        return try await CommandRunner.output(of: .init(xcrunPath, arguments: ["--find", "docc"]))
    }
}
