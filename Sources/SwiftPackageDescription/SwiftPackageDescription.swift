import ExecutorCore
import Foundation
import LoggingKitWrapper

/// Namespace for Swift Package Manager description utilities.
public enum SPMDescription {
    /// Errors thrown by the SPM description layer.
    public enum Error: Swift.Error {
        /// The `swift` CLI could not be located at the given path.
        case notFoundCLI(String)
    }

    /// Factory for building `SPMCommand` instances.
    public enum Factory {
        /// Creates the default `SPMCommand` implementation.
        /// - Parameters:
        ///   - logger: Logger for command output.
        ///   - fileManager: File manager used for path resolution.
        ///   - verbose: Enables verbose shell output when `true`.
        public static func spmCommand(
            logger: LoggerWrapper,
            fileManager: FileManagerProtocol = FileManager.default,
            verbose: Bool = false
        ) -> SPMCommand {
            SPMServiceDefault(fileManager: fileManager, verbose: verbose)
        }
    }
}
