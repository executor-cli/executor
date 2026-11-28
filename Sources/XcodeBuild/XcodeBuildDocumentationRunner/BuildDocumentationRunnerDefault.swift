import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path
import SwiftPackageDescription

struct BuildDocumentationRunnerDefault: BuildDocumentationRunner {
    private let service: any XcodeBuildDocumentationService
    private let spmCommand: any SwiftPackageDescription.SPMCommand
    private let logger: any LoggingKitWrapper.LoggerWrapper
    private let commands: any XcodeBuildDocumentationExecutorService
    private let filterDoccArchivesUseCase: any FilterDoccArchivesUseCase

    init(
        service: any XcodeBuildDocumentationService,
        spmCommand: any SwiftPackageDescription.SPMCommand,
        logger: any LoggingKitWrapper.LoggerWrapper,
        commands: any XcodeBuildDocumentationExecutorService,
        filterDoccArchivesUseCase: any FilterDoccArchivesUseCase
    ) {
        self.service = service
        self.spmCommand = spmCommand
        self.logger = logger
        self.commands = commands
        self.filterDoccArchivesUseCase = filterDoccArchivesUseCase
    }

    func run(
        parameters: XcodeBuildParameters,
        documentationParameters: XcodeBuildDocumentationParameters,
        verbose: Bool
    ) async throws {
        let products = try await fetchProducts(parameters: parameters)

        // Run xcodebuild to generate all docarchives
        try await service.runXcodeBuild(
            parameters: parameters,
            verbose: verbose
        )

        let filterDoccArchives: [AbsolutePath] = try filterDoccarchives(
            products: products,
            documentationParameters: documentationParameters
        )

        // Find the docc executable, can change depend Xcode version
        logger.info(for: Self.self, message: "Starting fetch docPath")
        let doccPath = try await commands.doccPath()
        logger.info(for: Self.self, message: "Finished docPath is on: \(doccPath)")

        if filterDoccArchives.count == 1 {
            //  if we have scheme we generate just one documentation for specified scheme
            try await service.generateDocumentation(
                doccPath,
                doccarchive: filterDoccArchives[0],
                documentationParameters: documentationParameters,
                derivedData: parameters.derivedData,
                verbose: verbose
            )
        } else {
            // otherwise we generate multiple documentations for each filtered or all schemes
            try await service.generateDocumentations(
                doccPath,
                doccArchives: filterDoccArchives,
                documentationParameters: documentationParameters,
                derivedData: parameters.derivedData,
                verbose: verbose
            )
        }
    }

    private func fetchProducts(
        parameters: XcodeBuildParameters
    ) async throws -> [String] {
        logger.info(for: Self.self, message: "Starting swift-package-manager bump")
        let spmPath = parameters.projectPath?.directory ?? AbsolutePath.currentWorkingDirectory

        let spmInformation = try await spmCommand.dumpPackage(spmPath: spmPath)

        logger.info(for: Self.self, message: "Find \(spmInformation.products.count) public product(s)")

        let products = spmInformation.products.map(\.name)

        logger.info(
            for: Self.self,
            message: "Product(s) list",
            metadata: [
                "products": .array(products.map { .string($0) })
            ]
        )

        return products
    }

    private func filterDoccarchives(
        products: [String],
        documentationParameters: XcodeBuildDocumentationParameters
    ) throws -> [AbsolutePath] {
        // Derived Data to find where is all docarchives
        let derivedData = documentationParameters.derivedData

        // Find all docarchives inside the derived data
        let doccArchives = service.findDoccArchives(
            at: derivedData
        )

        // if no doc archive then we throw an error
        guard !doccArchives.isEmpty else {
            logger.error(
                for: Self.self,
                message: "Not found doccarchive",
                metadata: [
                    "derived_data": .string(derivedData.pathString)
                ]
            )
            throw
                BuildInputParserError
                .notFoundDocumentationArchivePath(derivedData)
        }

        logger.info(
            for: Self.self,
            message: "Documentation archives:",
            metadata: [
                "archives": .array(doccArchives.map { .string($0.pathString) })
            ]
        )

        // Get filtered array around authorized schemes to create a documentation
        let filterDoccArchives = filterDoccArchivesUseCase.filter(
            archives: doccArchives,
            products: products,
            excludingSchemes: documentationParameters.excludeSchemes
        )

        guard filterDoccArchives.count >= 1
        else {
            logger.error(
                for: Self.self,
                message: "Filtered doccarchive is empty.",
                metadata: [
                    "docc_archives": .array(doccArchives.map { .string($0.pathString) }),
                    "exclude_schemes": .array(documentationParameters.excludeSchemes.map { .string($0) })
                ]
            )
            throw BuildInputParserError.notFoundArchivePaths(
                products,
                excludes: documentationParameters.excludeSchemes
            )
        }

        logger.info(
            for: Self.self,
            message: "Filtered doccarchive:",
            metadata: [
                "filter_doccarchive": .array(filterDoccArchives.map { .string($0.pathString) })
            ]
        )

        return filterDoccArchives
    }
}
