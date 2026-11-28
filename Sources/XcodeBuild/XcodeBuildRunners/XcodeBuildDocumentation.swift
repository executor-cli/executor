import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path
import SwiftPackageDescription

/// Runner for generating Xcode documentation.
public enum XcodeBuildDocumentationRunner {
    /// Runs the documentation generation process.
    /// - Parameters:
    ///   - parameters: Build configuration parameters.
    ///   - documentationParameters: Documentation-specific parameters.
    ///   - verbose: Whether to enable verbose output. Defaults to `false`.
    /// - Throws: An error if the documentation generation fails.
    public static func run(
        parameters: XcodeBuildParameters,
        documentationParameters: XcodeBuildDocumentationParameters,
        service: XcodeBuildDocumentationService,
        verbose: Bool = false
    ) async throws {
        // Derived Data to find where is all docarchives
        let derivedData = documentationParameters.derivedData

        // Run xcodebuild to generate all docarchives
        try await service.runXcodeBuild(
            parameters: parameters,
            verbose: verbose
        )

        // Find all docarchives inside the derived data
        let doccArchives = service.findDoccArchives(
            at: derivedData
        )

        // if no doc archive then we throw an error
        guard !doccArchives.isEmpty else {
            throw
                BuildInputParserError
                .notFoundDocumentationArchivePath(derivedData)
        }

        // Find the docc executable, can change depend Xcode version
        let doccPath = try await CommandRunner.output(
            of: .init("/usr/bin/xcrun", arguments: ["--find", "docc"])
        )

        var filterDoccArchives: [AbsolutePath] = doccArchives

        // Get filtered array around authorized schemes to create a documentation
        if !documentationParameters.filterSchemes.isEmpty {
            let unique = filterDoccArchives.uniqued {
                $0.basenameWithoutExt == $1.basenameWithoutExt
            }
            filterDoccArchives = unique.filter {
                documentationParameters.filterSchemes.contains($0.basenameWithoutExt)
            }
        }

        // If is empty we throw an error
        guard !filterDoccArchives.isEmpty else {
            throw BuildInputParserError.derivedDataNotFound
        }
        guard filterDoccArchives.count >= 1
        else { throw BuildInputParserError.notFoundArchivePath(parameters.scheme) }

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

    /// Creates the default `BuildDocumentationRunner` wired with all required dependencies.
    /// - Parameters:
    ///   - service: Documentation service for generating DocC archives.
    ///   - spmCommand: Swift package command used to resolve product names.
    ///   - logger: Logger for build output.
    ///   - commands: Executor service for running `xcodebuild docbuild` commands.
    ///   - doccArchivesFilter: Filter applied to discovered `.doccarchive` outputs.
    public static func make(
        service: any XcodeBuildDocumentationService,
        spmCommand: any SwiftPackageDescription.SPMCommand,
        logger: any LoggingKitWrapper.LoggerWrapper,
        commands: any XcodeBuildDocumentationExecutorService,
        doccArchivesFilter: any FilterDoccArchivesUseCase
    ) -> any BuildDocumentationRunner {
        BuildDocumentationRunnerDefault(
            service: service,
            spmCommand: spmCommand,
            logger: logger,
            commands: commands,
            filterDoccArchivesUseCase: doccArchivesFilter
        )
    }

    /// Creates a `FilterDoccArchivesUseCase` for the specified filter strategy.
    /// - Parameter type: The filtering strategy (`default` or `withExternalLibraries`).
    public static func makeFilter(type: FilterDoccArchiveType) -> any FilterDoccArchivesUseCase {
        switch type {
        case .default:
            .default
        case .withExternalLibraries:
            .withExternalLibraries
        }
    }
}
