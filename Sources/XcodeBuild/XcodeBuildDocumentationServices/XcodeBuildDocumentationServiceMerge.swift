import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

struct XcodeBuildDocumentationServiceMerge: XcodeBuildDocumentationService {
    private let commandsService: XcodeBuildDocumentationExecutorService
    private let logger: LoggerWrapper
    private let fileManager: FileManagerProtocol
    private let generateIndexFile: GenerateIndexFileConfigurator
    private let generateDocumentationConfigurator: GenerateDocumentationConfiguratorInterface

    init(
        commandsService: XcodeBuildDocumentationExecutorService,
        logger: LoggerWrapper,
        fileManager: FileManagerProtocol,
        generateIndexFile: GenerateIndexFileConfigurator,
        generateDocumentationConfigurator: GenerateDocumentationConfiguratorInterface
    ) {
        self.commandsService = commandsService
        self.logger = logger
        self.fileManager = fileManager
        self.generateIndexFile = generateIndexFile
        self.generateDocumentationConfigurator = generateDocumentationConfigurator
    }

    func runXcodeBuild(
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        logger.info(
            for: Self.self,
            message: "Starting creating docc archives"
        )
        for platform in parameters.platforms {
            logger
                .info(
                    for: Self.self,
                    message: "Start for \(platform.rawValue) platform"
                )

            let configurator = try await XcodeBuildRunnerConfigurator()
                .setEnableClining(parameters: parameters)
                .setType(.documentation)
                .setProjectPath(parameters: parameters)
                .setSchemeAutomatically(parameters: parameters)
                .setConfiguration(parameters: parameters)
                .setPlatform(platform)
                .skipMacroValidation(parameters: parameters)
                .skipPackagePluginValidation(parameters: parameters)
                .setArguments(parameters: parameters)
                .setDerivedData(parameters: parameters)
                .setAutomaticPackageResolution(.enable)
                .setSCMProvider(.system)

            let commandArguments = try configurator.build()

            try await commandsService.generateDoccArchives(arguments: commandArguments, environments: [:])

            logger
                .info(
                    for: Self.self,
                    message: "End for \(platform.rawValue) platform"
                )
        }

        logger.info(
            for: Self.self,
            message: "Finished Docc archives creation"
        )
    }

    func generateDocumentations(
        _ doccPath: String,
        doccArchives: [AbsolutePath],
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        logger.info(
            for: Self.self,
            message: "Starting merging all doccArchives",
            metadata: ["doccArchives": .array(doccArchives.map(\.pathString).map { .string($0) })]
        )
        guard !doccArchives.isEmpty else {
            logger.error(for: Self.self, message: "Not found docc archives")
            throw BuildInputParserError.notFoundDoccArchives
        }

        let combinedFileName = "Combined.doccarchive"

        let combinedDoccArchives = try AbsolutePath(validating: fileManager.currentDirectoryPath).appending(
            component: combinedFileName
        )

        try rm(path: combinedDoccArchives, fileManager: fileManager, logger: logger)

        let arguments = ["merge"] + doccArchives.map { $0.pathString }

        try await commandsService.docc(arguments: arguments)

        try await generateDocumentations(
            doccPath,
            doccarchive: combinedDoccArchives,
            documentationParameters: documentationParameters,
            derivedData: derivedData,
            verbose: verbose
        )

        logger.info(
            for: Self.self,
            message: "Finished merging all doccArchives"
        )
    }

    func generateDocumentations(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        logger.info(
            for: Self.self,
            message: "Starting generation static documentation web site using merge tool",
            metadata: [
                "doccarchive": .string(doccarchive.pathString),
                "outputPath": .string(documentationParameters.outputPath.pathString),
                "hostingBasePath": .string(documentationParameters.hostingBasePath.or(""))
            ]
        )

        try rm(path: documentationParameters.outputPath, fileManager: fileManager, logger: logger)

        let arguments = try generateDocumentationConfigurator
            .setDefaultsArguments(for: doccarchive)
            .setOutputPath(documentationParameters.outputPath)
            .setHostingBasePath(documentationParameters.hostingBasePath)
            .build()

        try await commandsService.docc(arguments: arguments)

        logger.info(
            for: Self.self,
            message: "Starting generation index file to automatic redirection"
        )

        let content = generateIndexFile
            .generateIndexForDocumentations(
                doccArchives: [],
                hostingBasePath: documentationParameters.hostingBasePath
            )

        try write(for: content, outputPath: documentationParameters.outputPath)

        logger.info(
            for: Self.self,
            message: "Finished generation index file"
        )

        logger.info(
            for: Self.self,
            message: "Finished generation static documentation web site with merge tool"
        )
    }

    func generateDocumentation(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        logger.info(
            for: Self.self,
            message: "Starting generation static documentation web site",
            metadata: [
                "doccarchive": .string(doccarchive.pathString),
                "outputPath": .string(documentationParameters.outputPath.pathString),
                "hostingBasePath": .string(documentationParameters.hostingBasePath.or(""))
            ]
        )

        try rm(path: documentationParameters.outputPath, fileManager: fileManager, logger: logger)

        let arguments = try generateDocumentationConfigurator
            .setDefaultsArguments(for: doccarchive)
            .setOutputPath(documentationParameters.outputPath)
            .setHostingBasePath(documentationParameters.hostingBasePath)
            .build()

        try await commandsService.docc(arguments: arguments)

        logger.info(
            for: Self.self,
            message: "Starting generation index file to automatic redirection"
        )

        let content = generateIndexFile
            .generateIndexForDocumentation(
                doccarchive: doccarchive,
                hostingBasePath: documentationParameters.hostingBasePath
            )

        try write(for: content, outputPath: documentationParameters.outputPath)

        logger.info(
            for: Self.self,
            message: "Finished generation index file"
        )

        logger.info(
            for: Self.self,
            message: "Finished generation static documentation web site"
        )
    }
}
