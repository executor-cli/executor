import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

/// A factory for creating `DocumentationParameters` for documentation generation.
///
/// This enum provides a set of methods or properties for constructing the necessary parameters required
/// for generating documentation, such as file paths, configuration options, and other settings.
public enum DocumentationParametersFactory {
    /// A static method that builds an instance of `XcodeBuildDocumentationParameters` with the provided
    /// configurations.
    ///
    /// This method is used to construct the necessary parameters for building documentation based on Xcode
    /// build schemes.
    /// It allows customization of the output path, derived data location, and filtering of specific schemes.
    ///
    /// - Parameters:
    ///   - outputPath: The absolute path where the documentation will be saved. If `nil`, a default location
    /// will be used.
    ///   - hostingBasePath: The base path for hosting the documentation. Defaults to `nil`.
    ///   - derivedData: The path to the derived data folder, which is used for build intermediates. Defaults
    /// to `nil`.
    ///   - filterSchemes: A list of schemes to filter and include in the build process. Defaults to an empty
    /// array, meaning all schemes are included.
    ///   - excludeSchemes: The list of excluded schemes from the generated documentation
    ///
    /// - Returns: A fully constructed `XcodeBuildDocumentationParameters` object based on the provided
    /// configurations.
    public static func build(
        outputPath: AbsolutePath?,
        hostingBasePath: String? = nil,
        derivedData: AbsolutePath? = nil,
        filterSchemes: [String] = [],
        excludeSchemes: [String] = [],
        filter: FilterDoccArchiveType = .default,
        output: XcodeBuildOutputSettings = .default
    ) -> XcodeBuildDocumentationParameters {
        let _derivedData = derivedData ?? XcodeBuildParametersFactory.defaultDerivedDataPath()
        var _outputPath = defaultOutputDataPath()
        if let outputPath, !outputPath.isCurrentWorkingDirectory {
            _outputPath = outputPath
        }
        return XcodeBuildDocumentationParameters(
            outputPath: _outputPath,
            derivedData: _derivedData,
            hostingBasePath: hostingBasePath,
            filterSchemes: filterSchemes,
            excludeSchemes: excludeSchemes,
            filter: filter,
            output: output
        )
    }

    static func defaultOutputDataPath(
        _ component: String = "public",
        for projectPath: AbsolutePath = AbsolutePath.currentWorkingDirectory
    ) -> AbsolutePath {
        projectPath.appending(component: component)
    }
}

/// A factory for constructing `XcodeBuildParameters` to configure Xcode build commands.
///
/// This enum provides methods for building `XcodeBuildParameters` with various configuration options,
/// such as project path, build scheme, platform targets, code coverage, cleaning options, and other build
/// settings.
///
/// The factory allows for easy creation of build parameters for different Xcode project setups and build
/// configurations.
public enum XcodeBuildParametersFactory {
    /// A factory for building `XcodeBuildParameters` to configure Xcode build commands.
    ///
    /// This enum provides a static method to construct `XcodeBuildParameters` with customizable options,
    /// such as project path, build configuration, platforms, and various build-related settings.
    ///
    /// - Parameters:
    ///   - projectPath: The absolute path to the Xcode project or workspace. This is required to locate the
    /// project for building.
    ///   - scheme: The scheme to use for building the project. This is optional and can be `nil`.
    ///   - configuration: The build configuration to use. Defaults to `"Debug"`. Can be set to `"Release"` or
    /// other custom configurations.
    ///   - enableCodeCoverage: A flag to enable code coverage during the build process. Defaults to `true`.
    ///   - enableAutomaticPackageResolution: Enable automatic package resolution.
    ///   - enableClining: A flag to enable cleaning the build before starting. Defaults to `false`.
    ///   - platforms: A list of platforms to build for. Defaults to iOS (`[.iOS]`).
    ///   - derivedData: The absolute path for the derived data directory. If `nil`, defaults to a
    /// system-generated path.
    ///   - archivePath: The archive path for saving archive.
    ///   - exportArchivePath: The export archive contain the final app for iOS or macOS.
    ///   - exportOptionsPlist: The export options plist contain the parameters needed for exporting app.
    ///   - enableXcodeSummary: A flag to enable Xcode summary output for the build. Defaults to `false`.
    ///   - arguments: A list of additional arguments to pass to the `xcodebuild` command. Defaults to an
    /// empty array.
    ///
    /// - Throws: An error if any invalid parameters are provided or if the build configuration cannot be
    /// created.
    ///
    /// - Returns: A fully configured `XcodeBuildParameters` object ready for execution.
    public static func build(
        projectPath: AbsolutePath?,
        scheme: String?,
        configuration: String = "Debug",
        enableCodeCoverage: Bool = true,
        enableClining: Bool = false,
        enableAutomaticPackageResolution: ConfiguratorFlag = .enable,
        platforms: [Platform] = [.iOS],
        derivedData: AbsolutePath? = nil,
        archivePath: AbsolutePath? = nil,
        exportArchivePath: AbsolutePath? = nil,
        exportOptionsPlist: AbsolutePath? = nil,
        enableXcodeSummary: Bool = false,
        allowProvisioningUpdates: Bool = false,
        arguments: [String] = [],
        output: XcodeBuildOutputSettings = .default
    ) throws -> XcodeBuildParameters {
        let _projectPath = try findProjectPath(path: projectPath)
        let _derivedData = derivedData ?? defaultDerivedDataPath()
        let _archives = archivePath ?? defaultArchivePath()
        let _exportArchives = exportArchivePath ?? defaultExportArchivePath()

        return XcodeBuildParameters(
            scheme: scheme,
            projectPath: _projectPath,
            configuration: configuration,
            enableCodeCoverage: enableCodeCoverage,
            enableClining: enableClining,
            platforms: Set(platforms),
            derivedData: _derivedData,
            archivePath: _archives,
            exportArchivePath: _exportArchives,
            exportOptionsPlist: exportOptionsPlist,
            enableXcodeSummary: enableXcodeSummary,
            enableAutomaticPackageResolution: enableAutomaticPackageResolution,
            arguments: arguments,
            allowProvisioningUpdates: allowProvisioningUpdates,
            output: output
        )
    }

    /// Builds `XcodeBuildParameters` specifically for Swift Package Manager (SPM) based projects.
    ///
    /// This static function creates and returns an `XcodeBuildParameters` object configured for building a
    /// Swift package
    /// with options for scheme, configuration, code coverage, platform targets, derived data, and additional
    /// arguments.
    ///
    /// Using this build you can't archive and export iOS and macOS app
    ///
    /// - Parameters:
    ///   - scheme: The build scheme to use.
    ///   - configuration: The build configuration (e.g., "Debug" or "Release"). Default is "Debug".
    ///   - enableCodeCoverage: Flag to enable code coverage during the build. Default is `true`.
    ///   - enableClining: Flag to enable cleaning before the build. Default is `false`.
    ///   - platforms: List of target platforms to build for (e.g., `.iOS`, `.macOS`). Default is `[.iOS]`.
    ///   - derivedData: The path to the derived data folder, if specified.
    ///   - enableXcodeSummary: Flag to enable Xcode build summary. Default is `false`.
    ///   - arguments: Additional arguments to pass to the `xcodebuild` command
    ///   - platformSpecifications: The platform configuration contain platform and device name and device
    /// runtime
    /// - Returns: A fully configured `XcodeBuildParameters` instance for building a Swift Package.
    ///
    /// - Throws: Will throw an error if there are issues in constructing the build parameters.
    public static func buildForSPM(
        scheme: String?,
        configuration: String = "Debug",
        enableCodeCoverage: Bool = true,
        enableClining: Bool = false,
        platforms: [Platform] = [.iOS],
        derivedData: AbsolutePath? = nil,
        enableXcodeSummary: Bool = false,
        arguments: [String] = [],
        platformSpecifications: Set<XcodePlatformSpecification> = [.default(for: .iOS)],
        output: XcodeBuildOutputSettings = .default
    ) -> XcodeBuildParameters {
        let _derivedData = derivedData ?? defaultDerivedDataPath()

        return XcodeBuildParameters(
            scheme: scheme,
            projectPath: nil,
            configuration: configuration,
            enableCodeCoverage: enableCodeCoverage,
            enableClining: enableClining,
            platforms: Set(platforms),
            derivedData: _derivedData,
            enableXcodeSummary: enableXcodeSummary,
            enableAutomaticPackageResolution: .enable,
            arguments: arguments,
            platformSpecifications: platformSpecifications,
            output: output
        )
    }

    /// Finds and returns the project path from the given absolute path or the current working directory.
    ///
    /// This method attempts to locate an Xcode project (`.xcodeproj`) or workspace (`.xcworkspace`) from
    /// the provided path. If no path is provided, it searches the current working directory for a workspace
    /// or project file.
    ///
    /// - Parameter path: The absolute path to the Xcode project or workspace. If `nil`, the method searches
    ///   the current working directory.
    /// - Returns: A `ProjectPath` enum value indicating whether the found path is a `.project` or
    /// `.workspace`.
    /// - Throws: `BuildInputParserError.projectNotFound` if the provided path does not exist.
    /// - Throws: `BuildInputParserError.nonSupportedProject` if the file extension is not `.xcodeproj` or
    ///   `.xcworkspace`.
    /// - Throws: `BuildInputParserError.projectNotFoundInWorkingDirectory` if no project or workspace is
    /// found
    ///   in the current working directory.
    public static func findProjectPath(path: AbsolutePath?) throws -> ProjectPath {
        if let path {
            guard FileManager.default.fileExists(atPath: path.pathString) else {
                throw BuildInputParserError.projectNotFound(path)
            }

            if path.extension == "xcodeproj" {
                return .project(path)
            } else if path.extension == "xcworkspace" {
                return .workspace(path)
            } else {
                throw BuildInputParserError.nonSupportedProject(path)
            }
        } else {
            let currentWorkingDirectory = AbsolutePath.currentWorkingDirectory
            if let workspacePath = currentWorkingDirectory.glob(pattern: "*.xcworkspace").first {
                return .workspace(workspacePath)
            } else if let projectPath = currentWorkingDirectory.glob(pattern: "*.xcodeproj").first {
                return .project(projectPath)
            } else {
                throw BuildInputParserError.projectNotFoundInWorkingDirectory(currentWorkingDirectory)
            }
        }
    }

    static func defaultDerivedDataPath(
        _ component: String = "DerivedData",
        for projectPath: AbsolutePath = AbsolutePath.currentWorkingDirectory
    ) -> AbsolutePath {
        projectPath.appending(component: component)
    }

    static func defaultArchivePath(
        _ component: String = "Archives",
        for projectPath: AbsolutePath = AbsolutePath.currentWorkingDirectory
    ) -> AbsolutePath {
        projectPath.appending(component: component)
    }

    static func defaultExportArchivePath(
        _ component: String = "ExportArchives",
        for projectPath: AbsolutePath = AbsolutePath.currentWorkingDirectory
    ) -> AbsolutePath {
        projectPath.appending(component: component)
    }
}

/// A factory for creating instances of `XcodeBuildDocumentationService`.
///
/// Provides methods for creating different types of `XcodeBuildDocumentationService` instances.
///
/// - Methods:
///   - `build`: Creates a default `XcodeBuildDocumentationService` instance.
///   - `buildMultiPlatform`: Creates a multi-platform `XcodeBuildDocumentationService` instance.
public enum XcodeBuildDocumentationServiceFactory {
    /// Creates a default `XcodeBuildDocumentationService` instance.
    ///
    /// - Returns: A default `XcodeBuildDocumentationService` implementation.
    public static func build() -> XcodeBuildDocumentationService {
        XcodeBuildDocumentationServiceDefault()
    }

    /// Creates a multi-platform `XcodeBuildDocumentationService` instance.
    ///
    /// - Returns: A multi-platform `XcodeBuildDocumentationService` implementation.
    public static func buildMultiPlatform() -> XcodeBuildDocumentationService {
        XcodeBuildDocumentationServiceMultiPlatform()
    }

    /// Creates a documentation using merge for multi-doc `XcodeBuildDocumentationService` instance.
    ///
    /// - Returns: A multi-platform `XcodeBuildDocumentationService` implementation.
    public static func buildWithMergeFeature(
        logger: LoggerWrapper,
        commandsService: XcodeBuildDocumentationExecutorService = makeDocumentationCommandService(),
        fileManager: FileManagerProtocol = FileManager.default,
        generateIndexFile: any GenerateIndexFileConfigurator = GenerateIndexFileConfiguratorFactory.make(
            using: .merge
        )
    ) -> XcodeBuildDocumentationService {
        XcodeBuildDocumentationServiceMerge(
            commandsService: commandsService,
            logger: logger,
            fileManager: fileManager,
            generateIndexFile: generateIndexFile,
            generateDocumentationConfigurator: GenerateDocumentationConfigurator()
        )
    }

    /// Creates a multi-platform documentation using merge for multi-doc `XcodeBuildDocumentationService`
    /// instance.
    ///
    /// - Returns: A multi-platform `XcodeBuildDocumentationService` implementation.
    public static func buildMultiPlatformWithMergeFeature(
        logger: LoggerWrapper,
        commandsService: XcodeBuildDocumentationExecutorService = makeDocumentationCommandService(),
        fileManager: FileManagerProtocol = FileManager.default,
        generateIndexFile: any GenerateIndexFileConfigurator = GenerateIndexFileConfiguratorFactory.make(
            using: .merge
        ),
        verbose: Bool = false
    ) -> XcodeBuildDocumentationService {
        XcodeBuildDocumentationServiceMergeMultiPlatform(
            commandsService: commandsService,
            logger: logger,
            fileManager: fileManager,
            generateIndexFile: generateIndexFile,
            doccBuildDocumentationArguments: DoccBuildDocumentationRunnerArgumentsDefault(),
            buildDocumentationRunnerArguments: XcodeBuildDocumentationRunnerArgumentsMultiPlatform(
                verbose: verbose
            )
        )
    }

    /// Creates the default documentation command executor service.
    /// - Parameters:
    ///   - verbose: Enables verbose shell output when `true`.
    ///   - fileManager: File manager for path operations.
    public static func makeDocumentationCommandService(
        verbose: Bool = false,
        fileManager: FileManagerProtocol = FileManager.default
    ) -> any XcodeBuildDocumentationExecutorService {
        XcodeBuildDocumentationExecutorServiceDefault(
            verbose: verbose,
            fileManager: fileManager
        )
    }
}

/// A factory for creating instances of `XcodeBuildServices`.
///
/// Provides a method for creating a default `XcodeBuildServices` instance.
public enum XcodeBuildServicesFactory {
    /// Creates a default `XcodeBuildServices` instance.
    ///
    /// - Returns: A default `XcodeBuildServices` implementation.
    public static func makeXcodeCommandForTest() -> XcodeBuildServices {
        XcodeBuildServicesDefault()
    }

    /// Creates a build service for archiving operations.
    /// - Returns: An `XcodeBuildServices` implementation for archiving.
    public static func makeXcodeCommandForArchive(
        signingKeychainPath: AbsolutePath? = nil
    ) -> XcodeBuildServices {
        XcodeBuildServicesArchive(signingKeychainPath: signingKeychainPath)
    }

    /// Creates a build service for exporting archives.
    /// - Returns: An `XcodeBuildServices` implementation for exporting archives.
    public static func makeXcodeCommandForExportArchive() -> XcodeBuildServices {
        XcodeBuildServicesExportArchive()
    }

    /// Creates a build service for exporting XCTest runners.
    /// - Returns: An `XcodeBuildServices` implementation for exporting test runners.
    public static func makeXcodeCommandForExportXCTRunner() -> XcodeBuildServices {
        XcodeBuildServicesExportXCTRunner()
    }

    /// Creates a build service for Swift Package Manager (SPM) builds.
    /// - Returns: An `XcodeBuildServices` implementation for building Swift packages using xcodebuild.
    public static func makeXcodeCommandForSPMTest() -> XcodeBuildServices {
        XcodeBuildServicesSPMBuild()
    }
}
