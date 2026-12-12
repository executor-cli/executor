import ArchiveKit
import ExecutorCore
import Foundation
import LoggingKitWrapper

/// A namespace for building Swift CLI executables for different platforms.
///
/// `SwiftBuildExecutable` provides functionality to build and package Swift command-line
/// executables for macOS (Darwin) and Linux platforms. It handles the complete build pipeline
/// including compilation, packaging, and archiving into distributable tar.gz files.
///
/// ## Overview
///
/// Use this module to create portable CLI executables that can be distributed across
/// different architectures (arm64, x86_64) and platforms (macOS, Linux).
///
/// ## Example Usage
///
/// ```swift
/// let runner = SwiftCliBuildRunner.Factory.makeRunnerDefault(
///     swiftReleaseUseCase: SwiftBuildExecutable.Factory.makeSwiftReleaseUseCase(platform: .darwin),
///     archiveService: ArchiveServiceFactory.makeArchiveTarGz(verbose: false),
///     printer: PrinterFactory.create(),
///     defaultBundleID: "com.example.app",
///     verbose: true
/// )
///
/// let options = SwiftCliBuildRunner.Factory.makeOptions(
///     platform: .darwin,
///     archs: [.arm, .x86],
///     scheme: "MyApp",
///     tag: "1.0.0",
///     exportArchivePath: nil
/// )
///
/// try runner.build(options: options)
/// ```
public enum SwiftCliBuildRunner: Sendable {
    /// Configuration options for building a Swift CLI executable.
    ///
    /// Contains all the parameters needed to configure a build operation including
    /// the target platform, architectures, scheme name, version tag, and output path.
    public struct Options: Sendable {
        /// The target platform for the build (darwin or linux).
        let platform: SwiftBuildPlatform

        /// The set of CPU architectures to build for (arm64, x86_64).
        let archs: Set<String>

        /// The Swift package scheme/product name to build.
        let scheme: String

        /// The version tag for the build (e.g., "1.0.0").
        let tag: String

        /// The directory path where the built archive will be exported.
        let exportArchivePath: AbsolutePath

        /// Whether to enable cleaning of intermediate build artifacts.
        let enableClining: Bool
    }

    /// A protocol defining the interface for building Swift CLI executables.
    ///
    /// Conforming types implement the build logic for creating distributable
    /// CLI executable packages.
    public protocol Runner: Sendable {
        /// Builds the Swift CLI executable with the specified options.
        ///
        /// This method performs the complete build pipeline:
        /// 1. Cleans the export directory
        /// 2. Builds the executable for each specified architecture
        /// 3. Creates a container folder with the executable and its dependencies
        /// 4. Archives the result into a distributable tar.gz file
        ///
        /// - Parameter options: The build configuration options.
        /// - Throws: An error if any step in the build process fails.
        func build(options: Options) async throws
    }

    /// Factory methods for creating build components.
    ///
    /// Provides convenient factory methods for creating runners, options,
    /// and platform-specific release use cases.
    public enum Factory: Sendable {
        /// Creates a default runner for building Swift CLI executables.
        ///
        /// - Parameters:
        ///   - swiftReleaseUseCase: The use case for handling Swift release builds.
        ///   - archiveService: The service for creating archives (tar.gz).
        ///   - printer: The printer for outputting build progress messages.
        ///   - defaultBundleID: The default bundle identifier prefix (e.g., "com.example").
        ///   - currentDirectory: The current working directory. Defaults to the process working directory.
        ///   - fileManager: The file manager for file operations. Defaults to `FileManager.default`.
        ///   - verbose: Whether to output verbose build information.
        /// - Returns: A configured ``Runner`` instance.
        public static func makeRunnerDefault(
            swiftReleaseUseCase: any SwiftReleaseUseCase,
            archiveService: any ArchiveService,
            printer: any Printer,
            defaultBundleID: String,
            currentDirectory: AbsolutePath = .currentWorkingDirectory,
            fileManager: FileManagerProtocol = FileManager.default,
            verbose: Bool,
            logger: (any LoggerWrapper)? = nil
        ) -> Runner {
            SwiftBuildExecutableRunnerDefault(
                swiftReleaseUseCase: swiftReleaseUseCase,
                archiveService: archiveService,
                printer: printer,
                defaultBundleID: defaultBundleID,
                currentDirectory: currentDirectory,
                fileManager: fileManager,
                verbose: verbose,
                logger: logger
            )
        }

        /// Creates build options with the specified configuration.
        ///
        /// - Parameters:
        ///   - platform: The target platform (darwin or linux).
        ///   - archs: The set of architectures to build for.
        ///   - scheme: The Swift package scheme/product name.
        ///   - tag: The version tag for the build.
        ///   - exportArchivePath: The export path. If `nil`, uses a default temporary path.
        ///   - enableClining: Whether to enable build artifact cleaning. Defaults to `false`.
        /// - Returns: Configured ``Options`` for the build.
        public static func makeOptions(
            platform: SwiftBuildPlatform,
            archs: Set<String>,
            scheme: String,
            tag: String,
            exportArchivePath: AbsolutePath?,
            enableClining: Bool = false
        ) -> Options {
            let _exportArchivePath = exportArchivePath ?? .exportArchivePath

            return Options(
                platform: platform,
                archs: archs,
                scheme: scheme,
                tag: tag,
                exportArchivePath: _exportArchivePath.appending(component: "exports"),
                enableClining: enableClining
            )
        }

        /// Creates a platform-specific Swift release use case.
        ///
        /// Returns the appropriate use case implementation based on the target platform:
        /// - For Darwin (macOS): Uses standard Swift build flags
        /// - For Linux: Uses additional flags for static linking (`-static-stdlib`)
        ///
        /// - Parameters:
        ///   - platform: The target platform.
        ///   - swiftReleaseService: The underlying release service. Defaults to a new service instance.
        /// - Returns: A platform-appropriate ``SwiftReleaseUseCase`` implementation.
        public static func makeSwiftReleaseUseCase(
            platform: SwiftBuildPlatform,
            swiftReleaseService: any SwiftReleaseService = makeSwiftReleaseService()
        ) -> any SwiftReleaseUseCase {
            switch platform {
            case .darwin:
                SwiftReleaseUseCaseDefault(
                    swiftReleaseService: swiftReleaseService
                )
            case .linux:
                SwiftReleaseUseCaseLinux(
                    swiftReleaseService: swiftReleaseService
                )
            }
        }

        /// Creates a Swift release service for executing build commands.
        ///
        /// - Parameter creationLogsPath: The path for storing build logs.
        ///   If `nil`, uses the current working directory.
        /// - Returns: A configured ``SwiftReleaseService`` instance.
        public static func makeSwiftReleaseService(
            creationLogsPath: AbsolutePath? = nil
        ) -> any SwiftReleaseService {
            let _creationLogsPath = creationLogsPath ?? .currentWorkingDirectory
            return SwiftReleaseServiceDefault(
                creationLogsPath: _creationLogsPath,
                fileManager: FileManager.default
            )
        }
    }
}
