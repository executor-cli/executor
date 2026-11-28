import CommandLineKit
@preconcurrency import ExecutorCore

public enum SwiftBuildArch: String, Hashable, Sendable, CaseIterable {
    case arm = "arm64"
    case x86 = "x86_64"
}

public enum SwiftBuildPlatform: String, Hashable, Sendable, CaseIterable {
    case darwin
    case linux
}

public protocol SwiftBuildService: Sendable {
    func build(
        arch: SwiftBuildArch,
        parameters: [String],
        creationLogsPath: AbsolutePath?,
        fileManager: FileManagerProtocol,
        verbose: Bool
    ) async throws

    func showBuildPath(
        arch: SwiftBuildArch,
        parameters: [String],
        verbose: Bool
    ) async throws -> String
}

struct SwiftBuildServiceDefault: SwiftBuildService {
    func build(
        arch: SwiftBuildArch,
        parameters: [String],
        creationLogsPath: AbsolutePath?,
        fileManager: FileManagerProtocol,
        verbose: Bool
    ) async throws {
        let arguments = [
            "build",
            "--configuration",
            "release",
            "--arch",
            arch.rawValue
        ] + parameters

        try await CommandRunner.runLogged(
            .init("/usr/bin/swift", arguments: arguments),
            logs: CommandOutputHandlerOutputFile(
                creationLogsPath: creationLogsPath ?? .currentWorkingDirectory,
                fileManager: fileManager
            ),
            verbose: verbose
        )
    }

    func showBuildPath(
        arch: SwiftBuildArch,
        parameters: [String],
        verbose: Bool
    ) async throws -> String {
        let arguments = [
            "build",
            "--configuration",
            "release",
            "--arch",
            arch.rawValue,
            "--show-bin-path"
        ] + parameters

        return try await CommandRunner.output(
            of: .init("/usr/bin/swift", arguments: arguments),
            verbose: verbose
        )
    }
}
