import Path
@testable import XcodeBuild

extension XcodeBuildDocumentationParameters {
    static func fixture(
        outputPath: AbsolutePath? = nil,
        derivedData: AbsolutePath? = nil,
        hostingBasePath: String? = nil,
        filterSchemes: [String] = [],
        excludeSchemes: [String] = []
    ) throws -> XcodeBuildDocumentationParameters {
        try XcodeBuildDocumentationParameters(
            outputPath: outputPath ?? AbsolutePath(validating: "/path/to/executor.doccarchive"),
            derivedData: derivedData ?? AbsolutePath(validating: "/path/to/executor.doccarchive"),
            hostingBasePath: hostingBasePath,
            filterSchemes: filterSchemes,
            excludeSchemes: excludeSchemes
        )
    }
}
