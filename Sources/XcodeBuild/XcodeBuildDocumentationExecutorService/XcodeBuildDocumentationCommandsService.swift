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

        try await CommandRunner.stream(
            .init(xcrunPath, arguments: arguments, environment: environments),
            outputHandler: CommandShellDataHandlerXcbeautify(),
            errorHandler: CommandShellDataHandlerXcbeautify(preserveUnbeautifiedLines: true),
            verbose: verbose
        )
    }

    func docc(arguments: [String]) async throws {
        let doccPath = try await doccPath()
        try await CommandRunner.stream(
            .init(doccPath, arguments: arguments),
            outputHandler: CommandShellDataHandlerDefault(),
            errorHandler: CommandShellDataHandlerDefault(),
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
