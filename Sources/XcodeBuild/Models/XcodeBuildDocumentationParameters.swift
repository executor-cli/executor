import Path

/// Parameters for Xcode documentation generation.
public struct XcodeBuildDocumentationParameters {
    let outputPath: AbsolutePath
    let derivedData: AbsolutePath
    let hostingBasePath: String?
    let filterSchemes: [String]
    let excludeSchemes: [String]
    let filter: FilterDoccArchiveType
    /// How the output of xcodebuild and docc is printed and logged.
    let output: XcodeBuildOutputSettings

    init(
        outputPath: AbsolutePath,
        derivedData: AbsolutePath,
        hostingBasePath: String? = nil,
        filterSchemes: [String] = [],
        excludeSchemes: [String] = [],
        filter: FilterDoccArchiveType = .default,
        output: XcodeBuildOutputSettings = .default
    ) {
        self.output = output
        self.outputPath = outputPath
        self.derivedData = derivedData
        self.hostingBasePath = hostingBasePath
        self.filterSchemes = filterSchemes
        self.excludeSchemes = excludeSchemes
        self.filter = filter
    }
}
