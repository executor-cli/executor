import CommandLineKit
import ExecutorCore

public protocol SwiftReleaseService: Sendable {
    func release(
        parameters: [String],
        logFile: String,
        verbose: Bool
    ) async throws

    func showReleasePath(
        parameters: [String],
        verbose: Bool
    ) async throws -> String
}

enum SwiftReleaseServiceError: Error {
    case notFoundCLI(String)
}

struct SwiftReleaseServiceDefault: SwiftReleaseService {
    private let creationLogsPath: AbsolutePath
    private let fileManager: FileManagerProtocol

    init(
        creationLogsPath: AbsolutePath,
        fileManager: FileManagerProtocol
    ) {
        self.creationLogsPath = creationLogsPath
        self.fileManager = fileManager
    }

    func release(
        parameters: [String],
        logFile: String,
        verbose: Bool
    ) async throws {
        guard let swiftPath = fileManager.pathForCLI(withName: "swift") else {
            throw SwiftReleaseServiceError.notFoundCLI("swift")
        }

        try await CommandRunner.runLogged(
            .init(swiftPath, arguments: parameters),
            logs: CommandOutputHandlerOutputFile(
                creationLogsPath: creationLogsPath.appending(component: logFile),
                fileManager: fileManager
            ),
            verbose: verbose
        )
    }

    func showReleasePath(
        parameters: [String],
        verbose: Bool
    ) async throws -> String {
        guard let swiftPath = fileManager.pathForCLI(withName: "swift") else {
            throw SwiftReleaseServiceError.notFoundCLI("swift")
        }

        return try await CommandRunner.output(of: .init(swiftPath, arguments: parameters), verbose: verbose)
    }
}

public protocol SwiftReleaseUseCase: Sendable {
    func release(
        arch: String,
        scheme: String,
        verbose: Bool
    ) async throws

    func getReleasePath(
        arch: String,
        verbose: Bool
    ) async throws -> AbsolutePath
}

struct SwiftReleaseUseCaseDefault: SwiftReleaseUseCase {
    private let swiftReleaseService: SwiftReleaseService

    init(swiftReleaseService: SwiftReleaseService) {
        self.swiftReleaseService = swiftReleaseService
    }

    func release(
        arch: String,
        scheme: String,
        verbose: Bool = false
    ) async throws {
        let arguments = [
            "build",
            "--configuration",
            "release",
            "--arch",
            arch,
            "--product",
            scheme
        ]

        try await swiftReleaseService.release(
            parameters: arguments,
            logFile: "\(SwiftBuildPlatform.darwin.rawValue)-\(arch)",
            verbose: verbose
        )
    }

    func getReleasePath(
        arch: String,
        verbose: Bool
    ) async throws -> AbsolutePath {
        let arguments = [
            "build",
            "--configuration",
            "release",
            "--arch",
            arch,
            "--show-bin-path"
        ]

        let urlString = try await swiftReleaseService.showReleasePath(
            parameters: arguments,
            verbose: verbose
        )

        return try AbsolutePath(validating: urlString)
    }
}

struct SwiftReleaseUseCaseLinux: SwiftReleaseUseCase {
    private let swiftReleaseService: SwiftReleaseService

    init(swiftReleaseService: SwiftReleaseService) {
        self.swiftReleaseService = swiftReleaseService
    }

    func release(
        arch: String,
        scheme: String,
        verbose: Bool
    ) async throws {
        let arguments = [
            "build",
            "--configuration",
            "release",
            "--arch",
            arch,
            "-Xswiftc", "-g",
            "-Xswiftc", "-static-stdlib",
            "--product",
            scheme
        ]

        try await swiftReleaseService.release(
            parameters: arguments,
            logFile: "log_\(SwiftBuildPlatform.linux.rawValue)-\(arch).log",
            verbose: verbose
        )
    }

    func getReleasePath(
        arch: String,
        verbose: Bool
    ) async throws -> AbsolutePath {
        let arguments = [
            "build",
            "--configuration",
            "release",
            "--arch",
            arch,
            "-Xswiftc", "-g",
            "-Xswiftc", "-static-stdlib",
            "--show-bin-path"
        ]

        let urlString = try await swiftReleaseService.showReleasePath(
            parameters: arguments,
            verbose: verbose
        )

        return try AbsolutePath(validating: urlString)
    }
}
