import CommandLineKit
import ExecutorCore
import Foundation

/// A factory responsible for creating instances conforming to `AgvToolOperation`.
public enum AgvToolOperationFactory: Sendable {
    /// Creates a new instance of `AgvToolOperation`.
    ///
    /// - Parameter verbose: Indicates whether the operation should output verbose logs. Defaults to `false`.
    /// - Returns: An object conforming to `AgvToolOperation`.
    public static func makeOperation(verbose: Bool = false) -> any AgvToolOperation {
        AgvToolOperationDefault(verbose: verbose)
    }
}

/// A protocol defining operations for managing versioning using `agvtool`.
///
/// Conforming types are expected to implement methods that update the build version and marketing version.
public protocol AgvToolOperation: Sendable {
    /// Sets a new build version using `agvtool`.
    ///
    /// - Parameter newVersion: The new build version to set.
    /// - Throws: An error if the operation fails.
    func setNewVersion(_ newVersion: String) async throws

    /// Sets a new marketing version using `agvtool`.
    ///
    ///     This function need to be use with the git tag value.
    ///
    /// - Parameter newMarketingVersion: The new marketing version to set.
    /// - Throws: An error if the operation fails.
    func setNewMarketingVersion(_ newMarketingVersion: String) async throws
}

struct AgvToolOperationDefault: AgvToolOperation, Sendable {
    private let verbose: Bool

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func setNewVersion(_ newVersion: String) async throws {
        try await agvtool(["new-version", newVersion])
    }

    func setNewMarketingVersion(_ newMarketingVersion: String) async throws {
        try await agvtool(["new-marketing-version", newMarketingVersion])
    }

    private func agvtool(_ arguments: [String]) async throws {
        let result = try await CommandRunner.output(
            of: .init("/usr/bin/xcrun", arguments: ["agvtool", "-noscm"] + arguments),
            verbose: verbose
        )
        if verbose {
            print("The result:\n\(result)")
        }
    }
}
