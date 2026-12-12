import ExecutorCore
import Foundation
import Path
import SecurityKit

/// Environment variables used for Apple API token operations.
public enum AppleAPITokenEnvironmentVariable {
    /// The Fastlane API token JSON from environment variable `FASTLANE_API_TOKEN_JSON`.
    public static let fastlaneAPIToken: String? = ProcessInfo.processInfo
        .environment["FASTLANE_API_TOKEN_JSON"]
}

public enum AppleAPITokenError: Error, Equatable, Sendable {
    case fastlaneFileNotFound
    case invalidKeyID
    case keyCreationFailed
}

public enum AppleAPITokenOperationFactory: Sendable {
    public static func make(
        directory: AbsolutePath = .currentWorkingDirectory,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false,
        jsonDecoder: JSONDecoder = JSONDecoder(),
        environment: @Sendable @escaping () -> [String: String] = { ProcessInfo.processInfo.environment }
    ) -> any AppleAPITokenOperation {
        AppleAPITokenOperationDefault(
            inputDirectory: directory,
            fileManager: fileManager,
            verbose: verbose,
            jsonDecoder: jsonDecoder,
            environment: environment
        )
    }

    public static func makeAppleDeveloperAPI(
        directory: AbsolutePath = .currentWorkingDirectory,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false,
        overrides: AppleAPICredentialOverrides = .none,
        environment: @Sendable @escaping () -> [String: String] = { ProcessInfo.processInfo.environment }
    ) -> any AppleAPITokenOperation {
        AppleAPITokenOperationAppleDeveloperAPI(
            directory: directory,
            fileManager: fileManager,
            verbose: verbose,
            overrides: overrides,
            environment: environment
        )
    }
}

public protocol AppleAPITokenOperation: Sendable {
    var directory: AbsolutePath { get }
    @discardableResult
    func loadFastlaneAPIToken() throws -> FastlaneAPITokenJSONModel
    func unloadFastlaneAPIToken() throws
    func deleteFastlaneAPITokenFile() throws
}
