import CommandLineKit
import ExecutorCore
import Foundation
import Path

public protocol NotaryToolOperation: Sendable {
    func submit(
        exportFile filePath: AbsolutePath,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Wait

    func wait(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Wait

    func history(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Histories

    func info(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Info

    func log(
        for id: String,
        destination: AbsolutePath,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Logging
}

/// Factory for creating `NotaryToolOperation` instances.
public enum NotaryToolOperationFactory {
    /// Creates a new notary tool operation instance.
    /// - Parameter verbose: Whether to enable verbose output. Defaults to `false`.
    /// - Returns: A notary tool operation instance.
    public static func make(verbose: Bool = false) -> any NotaryToolOperation {
        NotaryToolOperationDefault(verbose: verbose)
    }
}

struct NotaryToolOperationDefault: NotaryToolOperation {
    private let verbose: Bool

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func submit(
        exportFile filePath: Path.AbsolutePath,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Wait {
        var arguments = ["submit", filePath.pathString, "--wait"] + authenticationArguments(xcodeAuth)

        if force {
            arguments.append("--force")
        }

        return try await notarytool(arguments, decoding: NotarizeModel.Wait.self)
    }

    func wait(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Wait {
        try await notarytool(
            ["wait", id] + authenticationArguments(xcodeAuth),
            decoding: NotarizeModel.Wait.self
        )
    }

    func history(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Histories {
        try await notarytool(
            ["history"] + authenticationArguments(xcodeAuth),
            decoding: NotarizeModel.Histories.self
        )
    }

    func info(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Info {
        try await notarytool(
            ["info", id] + authenticationArguments(xcodeAuth),
            decoding: NotarizeModel.Info.self
        )
    }

    func log(
        for id: String,
        destination: AbsolutePath,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) async throws -> NotarizeModel.Logging {
        let file = destination
            .appending(component: "notarytool.json")

        // TODO: need to load the file notarytool.json and read the data and loop over issues to print it
        return try await notarytool(
            ["log", id, file.pathString] + authenticationArguments(xcodeAuth),
            decoding: NotarizeModel.Logging.self
        )
    }

    private func authenticationArguments(_ xcodeAuth: XcodeAuth) -> [String] {
        [
            "--key", xcodeAuth.authKeyP8File.pathString,
            "--key-id", xcodeAuth.privateKeyID,
            "--issuer", xcodeAuth.issuerID,
            "--output-format", "json"
        ]
    }

    private func notarytool<Model: Decodable & Sendable>(
        _ arguments: [String],
        decoding type: Model.Type
    ) async throws -> Model {
        let notarytool = try await CommandRunner.output(
            of: .init("/usr/bin/xcrun", arguments: ["-f", "notarytool"]),
            verbose: verbose
        )

        let command = CommandRunner.Command(
            notarytool,
            arguments: verbose ? arguments + ["--verbose"] : arguments
        )

        let result = try await CommandRunner.run(command)
        return try CommandOutputHandlerCodable(type: type).handleOutput(result.stdout)
    }
}

/// Data models for Apple notarization responses.
public enum NotarizeModel {
    // MARK: - Wait

    public struct Wait: Decodable, Sendable {
        public let id: String
        public let status: String
        public let message: String
    }

    // MARK: - Histories

    public struct Histories: Decodable, Sendable {
        public let history: [History]
        public let message: String
    }

    // MARK: - History

    public struct History: Decodable, Sendable {
        public let status: String
        public let name: String
        public let createdDate: String
        public let id: String
    }

    // MARK: - Welcome

    public struct Info: Decodable, Sendable {
        public let message: String
        public let id: String
        public let createdDate: String
        public let name: String
        public let status: String
    }

    // MARK: - Logging

    public struct Logging: Decodable, Sendable {
        public let message: String
        public let location: String
        public let id: String
    }
}

extension NotaryToolOperation {
    func submitAndCheckAcceptance(
        _ file: AbsolutePath, auth: XcodeAuth, log: DeploymentLog?
    ) async throws {
        log?.start("notarytool submit --wait for \(file)")
        let result = try await submit(exportFile: file, xcodeAuth: auth, force: false)
        log?.info("Notarization \(result.id) returned \(result.status)")
        guard result.status == "Accepted" else {
            throw DeployServiceError.invalidNotarization(
                id: result.id, message: result.message, status: result.status
            )
        }

        log?.finish()
    }
}
