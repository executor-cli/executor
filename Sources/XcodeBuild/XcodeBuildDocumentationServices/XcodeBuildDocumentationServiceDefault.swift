import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation
import Path

struct XcodeBuildDocumentationServiceDefault: XcodeBuildDocumentationService {
    func runXcodeBuild(
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        for platform in parameters.platforms {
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

            try await CommandRunner.stream(
                .init("/usr/bin/xcrun", arguments: commandArguments),
                outputHandler: CommandShellDataHandlerXcbeautify(),
                errorHandler: CommandShellDataHandlerXcbeautify(preserveUnbeautifiedLines: true),
                verbose: verbose
            )
        }
    }

    func generateDocumentations(
        _ doccPath: String,
        doccArchives: [AbsolutePath],
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        // loop arround all filtered docarchives
        for doccarchive in doccArchives {
            try await generateDocumentations(
                doccPath,
                doccarchive: doccarchive,
                documentationParameters: documentationParameters,
                derivedData: derivedData,
                verbose: verbose
            )
        }

        // generate a custom index file to be able to find easily
        let content = GenerateIndexFileConfiguratorFactory.make(using: .stencil)
            .generateIndexForDocumentations(
                doccArchives: doccArchives,
                hostingBasePath: documentationParameters.hostingBasePath
            )

        // write index file
        try write(for: content, outputPath: documentationParameters.outputPath)
    }

    func generateDocumentations(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        let arguments = try GenerateDocumentationConfigurator()
            .setDefaultsArguments(for: doccarchive)
            .setOutputPaths(documentationParameters.outputPath, for: doccarchive)
            .setHostingBasePath(using: documentationParameters, doccarchive: doccarchive)
            .build()
        try await CommandRunner.stream(
            .init(doccPath, arguments: arguments),
            outputHandler: CommandShellDataHandlerDefault(),
            errorHandler: CommandShellDataHandlerDefault(),
            verbose: verbose
        )
    }

    func generateDocumentation(
        _ doccPath: String,
        doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        let arguments = try GenerateDocumentationConfigurator()
            .setDefaultsArguments(for: doccarchive)
            .setOutputPath(documentationParameters.outputPath)
            .setHostingBasePath(documentationParameters.hostingBasePath)
            .build()
        try await CommandRunner.stream(
            .init(doccPath, arguments: arguments),
            outputHandler: CommandShellDataHandlerDefault(),
            errorHandler: CommandShellDataHandlerDefault(),
            verbose: verbose
        )

        let content = GenerateIndexFileConfiguratorFactory.make(using: .stencil)
            .generateIndexForDocumentation(
                doccarchive: doccarchive,
                hostingBasePath: documentationParameters.hostingBasePath
            )

        try write(for: content, outputPath: documentationParameters.outputPath)
    }
}
