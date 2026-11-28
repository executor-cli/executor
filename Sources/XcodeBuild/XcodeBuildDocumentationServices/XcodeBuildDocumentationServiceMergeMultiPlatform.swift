import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

struct XcodeBuildDocumentationServiceMergeMultiPlatform: XcodeBuildDocumentationService {
    private let commandsService: XcodeBuildDocumentationExecutorService
    private let logger: LoggerWrapper
    private let fileManager: FileManagerProtocol
    private let generateIndexFile: GenerateIndexFileConfigurator
    private let doccBuildDocumentationArguments: any DoccBuildDocumentationRunnerArguments
    private let buildDocumentationRunnerArguments: any XcodeBuildDocumentationRunnerArguments

    init(
        commandsService: XcodeBuildDocumentationExecutorService,
        logger: LoggerWrapper,
        fileManager: FileManagerProtocol,
        generateIndexFile: GenerateIndexFileConfigurator,
        doccBuildDocumentationArguments: any DoccBuildDocumentationRunnerArguments,
        buildDocumentationRunnerArguments: any XcodeBuildDocumentationRunnerArguments
    ) {
        self.commandsService = commandsService
        self.logger = logger
        self.fileManager = fileManager
        self.generateIndexFile = generateIndexFile
        self.doccBuildDocumentationArguments = doccBuildDocumentationArguments
        self.buildDocumentationRunnerArguments = buildDocumentationRunnerArguments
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
                    message: "Start build for \(platform.rawValue) platform"
                )
            let buildArguments = try await buildDocumentationRunnerArguments.build(
                parameters: parameters,
                platform: platform
            )

            try await commandsService.generateDoccArchives(
                arguments: buildArguments.0,
                environments: buildArguments.1
            )

            logger
                .info(
                    for: Self.self,
                    message: "Start documentation for \(platform.rawValue) platform"
                )

            let arguments = try await buildDocumentationRunnerArguments.documentation(
                parameters: parameters,
                platform: platform
            )

            try await commandsService.generateDoccArchives(
                arguments: arguments,
                environments: [:]
            )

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
        doccArchives: [Path.AbsolutePath],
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

        logger.info(
            for: Self.self,
            message: "Finished merging all doccArchives"
        )

        try await generateDocumentations(
            doccPath,
            doccarchive: combinedDoccArchives,
            documentationParameters: documentationParameters,
            derivedData: derivedData,
            verbose: verbose
        )

        let content = generateIndexFile
            .generateIndexForDocumentations(
                doccArchives: doccArchives,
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

    func generateDocumentations(
        _ doccPath: String,
        doccarchive: Path.AbsolutePath,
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

        let arguments = try doccBuildDocumentationArguments.buildForSingleDocumentation(
            withDoccArchives: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: derivedData
        )

        try await commandsService.docc(arguments: arguments)

        logger.info(
            for: Self.self,
            message: "Starting generation index file to automatic redirection"
        )
    }

    func generateDocumentation(
        _ doccPath: String,
        doccarchive: Path.AbsolutePath,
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

        let arguments = try doccBuildDocumentationArguments.buildForSingleDocumentation(
            withDoccArchives: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: derivedData
        )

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
