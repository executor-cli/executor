import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation
import Path

struct XcodeBuildDocumentationServiceMultiPlatform: XcodeBuildDocumentationService {
    func runXcodeBuild(
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        for platform in parameters.platforms {
            let configuratorBuild = try await XcodeBuildRunnerConfigurator()
                .setEnableClining(parameters: parameters)
                .setType(.build)
                .setProjectPath(parameters: parameters)
                .setSchemeAutomatically(parameters: parameters)
                .setConfiguration(parameters: parameters)
                .setPlatform(platform, isGeneric: .enable)
                .setDerivedData(parameters: parameters)
                .setAutomaticPackageResolution(.enable)
                .skipMacroValidation(parameters: parameters)
                .skipPackagePluginValidation(parameters: parameters)
                .setSCMProvider(.system)
                .setOtherSwiftFlags(forPlatform: platform, derivedData: parameters.derivedData)

            let commandArgumentsBuild = try configuratorBuild.build()

            try await CommandRunner.stream(
                .init(
                    "/usr/bin/xcrun",
                    arguments: commandArgumentsBuild,
                    environment: configuratorBuild.environments
                ),
                outputHandler: CommandShellDataHandlerXcbeautify(),
                errorHandler: CommandShellDataHandlerXcbeautify(preserveUnbeautifiedLines: true),
                verbose: verbose
            )

            let configurator = try await XcodeBuildRunnerConfigurator()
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
        doccArchives: [Path.AbsolutePath],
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
        doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        let arguments = try GenerateDocumentationConfigurator()
            .setConvertArguments(for: doccarchive)
            .setIndex()
            .setFallbackDisplayName(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleIdentifier(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleVersion(for: "0")
            .setAdditionalSymbolGraph(inside: derivedData, enabled: true)
            .allowArbitraryCatalogDirectories()
            .setOutputPaths(documentationParameters.outputPath, for: doccarchive)
            .setHostingBasePath(using: documentationParameters, doccarchive: doccarchive)
            .enableExperimentalExternalLinkSupport()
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
        doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?,
        verbose: Bool
    ) async throws {
        let arguments = try GenerateDocumentationConfigurator()
            .setConvertArguments(for: doccarchive)
            .setIndex()
            .setFallbackDisplayName(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleIdentifier(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleVersion(for: "0")
            .setOutputPath(documentationParameters.outputPath)
            .setAdditionalSymbolGraph(inside: derivedData, enabled: true)
            .setHostingBasePath(documentationParameters.hostingBasePath)
            .allowArbitraryCatalogDirectories()
            .enableExperimentalExternalLinkSupport()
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
