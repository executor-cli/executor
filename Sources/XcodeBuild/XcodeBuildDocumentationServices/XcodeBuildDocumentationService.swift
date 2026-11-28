import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

/// A protocol that defines methods for running Xcode build and generating documentation.
///
/// Conforming types must implement methods to run Xcode builds and generate documentation
/// based on provided parameters and paths.
///
/// - Methods:
///   - `runXcodeBuild`: Runs the Xcode build with the specified parameters and verbosity.
///   - `generateDocumentations`: Generates documentation from the provided `.docc` path and archive paths,
/// with specified parameters and verbosity.
///   - `generateDocumentations`: Generates documentation from the provided `.docc` path and a single
/// `.doccarchive` file, with specified parameters and verbosity.
///   - `generateDocumentation`: Generates documentation from the provided `.docc` path and a single
/// `.doccarchive` file, with specified parameters and verbosity.
public protocol XcodeBuildDocumentationService {
    /// Runs the Xcode build with the given parameters and verbosity.
    ///
    /// This is used to create `.doccarchive` using xcode
    ///
    /// - Parameters:
    ///   - parameters: The `XcodeBuildParameters` that define the build configuration.
    ///   - verbose: A `Bool` flag indicating whether the process should run in verbose mode.
    /// - Throws: An error if the build process fails.
    func runXcodeBuild(
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws

    /// Generates documentation from multiple `.docc` archives.
    ///
    /// - Parameters:
    ///   - doccPath: The path to the `.docc` documentation bundle.
    ///   - doccArchives: An array of `AbsolutePath` to the `.doccarchive` files.
    ///   - documentationParameters: The `XcodeBuildDocumentationParameters` to customize the documentation
    /// generation.
    ///   - derivedData: The `AbsolutePath` to the derived data, if applicable.
    ///   - verbose: A `Bool` flag indicating whether the process should run in verbose mode.
    /// - Throws: An error if the documentation generation fails.
    func generateDocumentations(
        _ doccPath: String,
        doccArchives: [AbsolutePath],
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws

    /// Generates documentation from a single `.doccarchive` file.
    ///
    /// - Parameters:
    ///   - doccPath: The path to the `.docc` documentation bundle.
    ///   - doccarchive: The `AbsolutePath` to the `.doccarchive` file.
    ///   - documentationParameters: The `XcodeBuildDocumentationParameters` to customize the documentation
    /// generation.
    ///   - derivedData: The `AbsolutePath` to the derived data, if applicable.
    ///   - verbose: A `Bool` flag indicating whether the process should run in verbose mode.
    /// - Throws: An error if the documentation generation fails.
    func generateDocumentations(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws

    /// Generates documentation from a single `.doccarchive` file (alternative method).
    ///
    /// - Parameters:
    ///   - doccPath: The path to the `.docc` documentation bundle.
    ///   - doccarchive: The `AbsolutePath` to the `.doccarchive` file.
    ///   - documentationParameters: The `XcodeBuildDocumentationParameters` to customize the documentation
    /// generation.
    ///   - derivedData: The `AbsolutePath` to the derived data, if applicable.
    ///   - verbose: A `Bool` flag indicating whether the process should run in verbose mode.
    /// - Throws: An error if the documentation generation fails.
    func generateDocumentation(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws
}

extension XcodeBuildDocumentationService {
    func write(
        for content: GenerateIndexFileConfigurator,
        outputPath: AbsolutePath,
        fileManager: FileManagerProtocol = FileManager.default
    ) throws {
        let indexFileName = "index.html"
        fileManager.createFile(
            atPath: outputPath.appending(component: indexFileName).pathString,
            contents: content.indexFileContent.data(using: .utf8),
            attributes: nil
        )
    }

    func findDocc(
        at path: AbsolutePath,
        scheme: String? = nil
    ) -> [AbsolutePath] {
        var pattern = "**/*.docc"
        if let scheme, !scheme.isEmpty {
            pattern = "**/\(scheme).docc"
        }
        return path.glob(pattern: pattern)
    }

    func findDoccArchives(
        at path: AbsolutePath,
        scheme: String? = nil
    ) -> [AbsolutePath] {
        var pattern = "**/*.doccarchive"
        if let scheme, !scheme.isEmpty {
            pattern = "**/\(scheme).doccarchive"
        }
        return path.glob(pattern: pattern)
    }

    func rm(
        path: AbsolutePath,
        fileManager: FileManagerProtocol,
        logger: LoggerWrapper
    ) throws {
        if fileManager.isDirectory(at: path.path) {
            logger.info(
                for: Self.self,
                message: "Folder already exist and will be removed.",
                metadata: [
                    "remove_folder": .string(path.pathString)
                ]
            )
            try fileManager.removeItem(at: path.path)
            logger.info(for: Self.self, message: "Folder was removed")
        }
    }
}
