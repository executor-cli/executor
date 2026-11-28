import Foundation

/// A protocol that defines the services for building Xcode projects.
///
/// Conforming types must implement the `build` method to execute an Xcode build process based on the
/// specified build type and parameters, with the option to enable verbose output.
public protocol XcodeBuildServices: Sendable {
    /// Builds the project for the specified type with the provided parameters.
    ///
    /// This method performs the build process for an Xcode project based on the given type of build,
    /// the necessary parameters, and whether verbose output is required.
    ///
    /// - Parameters:
    ///   - type: The type of Xcode build to perform (e.g., debug, release).
    ///   - parameters: The parameters needed for the build process, such as project settings.
    ///   - verbose: A flag indicating whether to enable verbose output for the build process.
    /// - Throws: An error if the build fails.
    func build(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws
}
