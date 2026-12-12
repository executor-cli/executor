import ArgumentParser
import LoggingKitWrapper
import SwiftPackageDescription
import XcodeBuild

struct Documentation: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "docc",
        abstract: "Generate documentation using custom cli.",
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

        logger.info(for: Self.self, message: "Starting documentation cli")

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

        let commands = XcodeBuildDocumentationServiceFactory.makeDocumentationCommandService(
            verbose: verbose
        )

        let documentationService = XcodeBuildDocumentationServiceFactory.buildWithMergeFeature(
            logger: logger,
            commandsService: commands
        )

        if documentationOptions.experimentalDocumentation {
            try await experimentalFeature(
                logger: logger,
                xcodeParameters: xcodeParameters,
                documentationParameters: documentationParameters,
                documentationService: documentationService,
                commands: commands
            )
        } else {
            logger.warning(
                for: Self.self,
                message: "This usage will be removed in the next major version. Use --experimental-documentation instead."
            )

            if documentationOptions.filterType != .default {
                logger.warning(
                    for: Self.self,
                    message: "--filter-type has no effect without --experimental-documentation"
                )
            }

            if !documentationOptions.excludeScheme.isEmpty {
                logger.warning(
                    for: Self.self,
                    message: "--exclude-scheme has no effect without --experimental-documentation"
                )
            }

            try await old(
                logger: logger,
                xcodeParameters: xcodeParameters,
                documentationParameters: documentationParameters,
                documentationService: documentationService
            )
        }
        logger.info(for: Self.self, message: "Finished documentation cli")
    }

    private func old(
        logger: LoggerWrapper,
        xcodeParameters: XcodeBuildParameters,
        documentationParameters: XcodeBuildDocumentationParameters,
        documentationService: XcodeBuildDocumentationService
    ) async throws {
        try await XcodeBuildDocumentationRunner.run(
            parameters: xcodeParameters,
            documentationParameters: documentationParameters,
            service: documentationService,
            verbose: verbose
        )
    }

    private func experimentalFeature(
        logger: LoggerWrapper,
        xcodeParameters: XcodeBuildParameters,
        documentationParameters: XcodeBuildDocumentationParameters,
        documentationService: XcodeBuildDocumentationService,
        commands: any XcodeBuildDocumentationExecutorService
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
