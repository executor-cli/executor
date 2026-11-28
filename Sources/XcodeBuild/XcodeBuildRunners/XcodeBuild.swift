import DestinationDevices
import ExecutorCore
import Foundation
import Path

/// Runner for executing Xcode build operations.
public enum XcodeBuild {
    /// Runs an Xcode build operation with the specified configuration.
    /// - Parameters:
    ///   - type: The type of build operation to perform.
    ///   - parameters: Build configuration parameters.
    ///   - verbose: Whether to enable verbose output. Defaults to `false`.
    ///   - xcodeBuildServices: The build service to use for execution.
    /// - Throws: An error if the build operation fails.
    public static func run(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters,
        verbose: Bool = false,
        xcodeBuildServices: XcodeBuildServices
    ) async throws {
        try await xcodeBuildServices.build(
            forType: type,
            parameters: parameters,
            verbose: verbose
        )
    }
}
