import CommandLineKit
import Foundation
import Path

public enum WorkspaceError: Error {
    case noScheme
    case noMainScheme
    case noMainPackageScheme
}

/// A protocol defining the interface for retrieving Xcode schemes from a project or workspace.
///
/// Implementations of this protocol provide methods to list all available schemes in an Xcode
/// project or workspace using the `xcodebuild -list` command.
public protocol XcodeSchemes {
    /// Retrieves all schemes from the specified Xcode project or workspace.
    ///
    /// - Parameters:
    ///   - projectPath: The path to the Xcode project or workspace. If `nil`, uses the current directory.
    ///   - verbose: Whether to enable verbose output during the operation.
    /// - Returns: A `Workspace` object containing the list of schemes and other project metadata.
    /// - Throws: An error if the xcodebuild command fails or the output cannot be parsed.
    func all(
        _ projectPath: ProjectPath?,
        verbose: Bool
    ) async throws -> Workspace
}

/// A factory for creating `XcodeSchemes` instances.
///
/// This enum provides factory methods for creating implementations of the `XcodeSchemes` protocol.
public enum XcodeSchemesFactory {
    /// Creates a default `XcodeSchemes` instance.
    /// - Returns: An `XcodeSchemes` implementation that uses `xcodebuild -list` to retrieve schemes.
    public static func make() -> XcodeSchemes {
        XcodeSchemesDefault()
    }
}

struct XcodeSchemesDefault: XcodeSchemes {
    func all(
        _ projectPath: ProjectPath?,
        verbose: Bool = false
    ) async throws -> Workspace {
        var arguments = ["xcodebuild"]

        if let projectPath {
            arguments += projectPath.arguments
        }

        arguments += [
            "-list",
            "-json"
        ]
        let result = try await CommandRunner.run(.init("/usr/bin/xcrun", arguments: arguments))

        return try CommandOutputHandlerCodable(type: XcodebuildList.self)
            .handleOutput(result.stdout)
            .workspace
    }
}
