import Foundation

/// Executes a DocC documentation build for one or more xcodebuild targets.
public protocol BuildDocumentationRunner {
    /// Runs the documentation build with the given parameters.
    /// - Parameters:
    ///   - parameters: Xcodebuild configuration (scheme, destination, etc.).
    ///   - documentationParameters: DocC-specific options (output path, hosting base, etc.).
    ///   - verbose: Enables verbose shell output when `true`.
    func run(
        parameters: XcodeBuildParameters,
        documentationParameters: XcodeBuildDocumentationParameters,
        verbose: Bool
    ) async throws
}
