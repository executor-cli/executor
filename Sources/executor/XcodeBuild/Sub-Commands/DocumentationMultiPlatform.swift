import ArgumentParser
import LoggingKitWrapper
import SwiftPackageDescription
import XcodeBuild

struct DocumentationMultiPlatform: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "docc-multiplatform",
        abstract: "Generate multi-platform documentation using custom cli for iOS and macOS in same time",
        discussion: ""
    )

    @OptionGroup
    var options: XcodeBuildOptions

    @OptionGroup
    var documentationOptions: DocumentationOptions

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    func run() async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
            for: "generating-documentation",
            verbose: verbose
        )

        logger.info(for: Self.self, message: "Starting multi documentation cli")

        logger.info(for: Self.self, message: "Argument: \(options.arguments.joined(separator: ", "))")

        let xcodeParameters = XcodeBuildParametersFactory.buildForSPM(
            scheme: options.scheme,
            configuration: options.configuration,
            enableCodeCoverage: options.enableCodeCoverage,
            enableClining: options.enableClining,
            platforms: options.platform,
            derivedData: options.derivedData,
            arguments: options.arguments,
            output: options.output.settings
        )

        let documentationParameters = DocumentationParametersFactory.build(
            outputPath: documentationOptions.outputPath,
            hostingBasePath: documentationOptions.hostingBasePath,
            derivedData: options.derivedData,
            filterSchemes: documentationOptions.filterScheme,
            excludeSchemes: documentationOptions.excludeScheme,
            filter: documentationOptions.filterType,
            output: options.output.settings
        )

        logger.info(for: Self.self, message: "verbose: \(verbose)")

        let commands = XcodeBuildDocumentationServiceFactory.makeDocumentationCommandService(
            verbose: verbose
        )

        let documentationService = XcodeBuildDocumentationServiceFactory.buildMultiPlatformWithMergeFeature(
            logger: logger,
            commandsService: commands,
            generateIndexFile: GenerateIndexFileConfiguratorFactory.make(
                using: .mergeMultiPlatform
            ),
            verbose: verbose
        )

        try await runner(
            logger: logger,
            xcodeParameters: xcodeParameters,
            documentationParameters: documentationParameters,
            documentationService: documentationService,
            commands: commands
        )

        logger.info(for: Self.self, message: "Finished documentation cli")
    }

    private func runner(
        logger: LoggerWrapper,
        xcodeParameters: XcodeBuildParameters,
        documentationParameters: XcodeBuildDocumentationParameters,
        documentationService: any XcodeBuildDocumentationService,
        commands: XcodeBuildDocumentationExecutorService
    ) async throws {
        let spmCommand = SPMDescription.Factory.spmCommand(
            logger: logger,
            verbose: verbose
        )

        let filter = XcodeBuildDocumentationRunner.makeFilter(
            type: documentationOptions.filterType
        )

        let runner = XcodeBuildDocumentationRunner.make(
            service: documentationService,
            spmCommand: spmCommand,
            logger: logger,
            commands: commands,
            doccArchivesFilter: filter
        )

        try await runner.run(
            parameters: xcodeParameters,
            documentationParameters: documentationParameters,
            verbose: verbose
        )
    }
}
