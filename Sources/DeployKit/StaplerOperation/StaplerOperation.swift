import CommandLineKit
import ExecutorCore
import Foundation
import Path

public protocol StaplerOperation: Sendable {
    func staple(
        exportFile filePath: AbsolutePath,
        verbose: Bool
    ) async throws
}

/// Factory for creating `StaplerOperation` instances.
public enum StaplerOperationFactory {
    /// Creates a new stapler operation instance.
    /// - Returns: A stapler operation instance.
    public static func make() -> any StaplerOperation {
        StaplerOperationDefault()
    }
}

struct StaplerOperationDefault: StaplerOperation {
    func staple(
        exportFile filePath: AbsolutePath,
        verbose: Bool = false
    ) async throws {
        let stapler = try await CommandRunner.output(
            of: .init("/usr/bin/xcrun", arguments: ["-f", "stapler"]),
            verbose: verbose
        )

        _ = try await CommandRunner.output(
            of: .init(stapler, arguments: ["staple", filePath.pathString]),
            verbose: verbose
        )

        _ = try await CommandRunner.output(
            of: .init(stapler, arguments: ["validate", filePath.pathString]),
            verbose: verbose
        )
    }
}
