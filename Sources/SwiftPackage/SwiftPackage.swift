import CommandLineKit
import ExecutorCore
import Foundation
import LoggingKitWrapper

// "trash"
// "pfetch", "neofetch"
// "htop"
// "ncdu"
// "speedread"
// "hollywood"
// "btm"
// "toipe
// "wordgrinde
// "micro" editor
// "espeak"

/// SwiftPackage Factory
public enum SwiftPackage: Sendable {
    /// test swift package
    /// - Parameters:
    ///   - parameters: SPM parameteres to forword
    ///   - creationLogsPath: The creation of logs location
    ///   - fileManager: The fileManager
    ///   - verbose: Enable verbose mode to print additional information
    public static func test(
        parameters: [String],
        creationLogsPath: AbsolutePath?,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false,
        logger: (any LoggerWrapper)? = nil
    ) async throws {
        try await run(
            "test",
            parameters: parameters,
            creationLogsPath: creationLogsPath,
            fileManager: fileManager,
            verbose: verbose,
            logger: logger
        )
    }

    /// build swift package
    /// - Parameters:
    ///   - parameters: SPM parameteres to forword
    ///   - creationLogsPath: The creation of logs location
    ///   - fileManager: The fileManager
    ///   - verbose: Enable verbose mode to print additional information
    public static func build(
        parameters: [String],
        creationLogsPath: AbsolutePath?,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false,
        logger: (any LoggerWrapper)? = nil
    ) async throws {
        try await run(
            "build",
            parameters: parameters,
            creationLogsPath: creationLogsPath,
            fileManager: fileManager,
            verbose: verbose,
            logger: logger
        )
    }

    private static func run(
        _ subcommand: String,
        parameters: [String],
        creationLogsPath: AbsolutePath?,
        fileManager: FileManagerProtocol,
        verbose: Bool,
        logger: (any LoggerWrapper)?
    ) async throws {
        if verbose {
            logger?.debug(for: Self.self, message: "[swift-package] Starting \(subcommand)")
        }
        do {
            // Resolved through PATH: Linux and mise toolchains have no /usr/bin/swift.
            try await CommandRunner.runLogged(
                .init("swift", arguments: [subcommand] + parameters),
                logs: CommandOutputHandlerOutputFile(
                    creationLogsPath: creationLogsPath ?? .currentWorkingDirectory,
                    fileManager: fileManager
                )
            )
        } catch {
            logger?.error(for: Self.self, message: "[swift-package] Failed \(subcommand)")
            throw error
        }
        if verbose {
            logger?.debug(for: Self.self, message: "[swift-package] Finished \(subcommand)")
        }
    }

    public static func buildService() -> any SwiftBuildService {
        SwiftBuildServiceDefault()
    }

    public static func makeLipoService() -> any LipoService {
        LipoServiceDefault()
    }
}

public struct CommandOutputHandlerOutputFile: CommandOutputHandler, Sendable {
    private let creationLogsPath: AbsolutePath
    private let fileManager: FileManagerProtocol

    public init(
        creationLogsPath: AbsolutePath,
        fileManager: FileManagerProtocol
    ) {
        self.creationLogsPath = creationLogsPath
        self.fileManager = fileManager
    }

    public func handleOutput(_ data: Data) throws -> String {
        let log = String(decoding: data, as: UTF8.self)
        try saveLogs(data)
        return log
    }

    func saveLogs(_ data: Data) throws {
        var url = creationLogsPath.path

        url.appendPathComponent(".")
        url.appendPathComponent("log.log")

        fileManager.createFile(atPath: url.path, contents: data, attributes: nil)
    }
}

extension CommandOutputHandlerOutputFile: CommandShellDataHandler {
    public func handle(_ data: Data) throws {
        try saveLogs(data)
    }
}

struct CommandShellDataHandlerDefault: CommandShellDataHandler {
    init() {}

    func handle(_ data: Data) throws {
        let lines = String(decoding: data, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .compactMap { String($0) }

        guard !lines.isEmpty else { return }

        print(lines.joined(separator: "\n"))
    }
}
