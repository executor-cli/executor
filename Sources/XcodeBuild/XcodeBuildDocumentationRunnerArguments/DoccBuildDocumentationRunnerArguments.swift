import ExecutorCore

protocol DoccBuildDocumentationRunnerArguments {
    func buildForMultiDocumentation(
        withDoccArchives doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    ) throws -> [String]

    func buildForSingleDocumentation(
        withDoccArchives doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    ) throws -> [String]
}

struct DoccBuildDocumentationRunnerArgumentsDefault: DoccBuildDocumentationRunnerArguments {
    func buildForMultiDocumentation(
        withDoccArchives doccarchive: AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    ) throws -> [String] {
        try GenerateDocumentationConfigurator()
            .setConvertArguments(for: doccarchive)
            .setIndex()
            .setFallbackDisplayName(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleIdentifier(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleVersion(for: "0.0.0")
            .setOutputPaths(documentationParameters.outputPath, for: doccarchive)
            .setAdditionalSymbolGraph(inside: derivedData, enabled: true)
            .setHostingBasePath(using: documentationParameters, doccarchive: doccarchive)
            .allowArbitraryCatalogDirectories()
            .enableExperimentalExternalLinkSupport()
            .build()
    }

    func buildForSingleDocumentation(
        withDoccArchives doccarchive: Path.AbsolutePath,
        documentationParameters: XcodeBuildDocumentationParameters,
        derivedData: AbsolutePath?
    ) throws -> [String] {
        try GenerateDocumentationConfigurator()
            .setConvertArguments(for: doccarchive)
            .setIndex()
            .setFallbackDisplayName(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleIdentifier(for: doccarchive.basenameWithoutExt)
            .setFallbackBundleVersion(for: "0.0.0")
            .setOutputPath(documentationParameters.outputPath)
            .setAdditionalSymbolGraph(inside: derivedData, enabled: true)
            .setHostingBasePath(documentationParameters.hostingBasePath)
            .allowArbitraryCatalogDirectories()
            .enableExperimentalExternalLinkSupport()
            .build()
    }
}
