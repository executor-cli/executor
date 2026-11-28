import Path
@testable import XcodeBuild

final class GenerateIndexFileConfiguratorMock: GenerateIndexFileConfigurator, @unchecked Sendable {
    // MARK: - indexFileContent

    var indexFileContent: String = ""

    // MARK: - generateIndexForDocumentation

    var generateIndexForDocumentationCallsCount = 0
    var generateIndexForDocumentationReceivedArguments: (doccarchive: AbsolutePath, hostingBasePath: String?)?

    func generateIndexForDocumentation(
        doccarchive: AbsolutePath,
        hostingBasePath: String?
    ) -> Self {
        generateIndexForDocumentationCallsCount += 1
        generateIndexForDocumentationReceivedArguments = (doccarchive, hostingBasePath)
        return self
    }

    // MARK: - generateIndexForDocumentations

    var generateIndexForDocumentationsCallsCount = 0
    var generateIndexForDocumentationsReceivedArguments: (
        doccArchives: [AbsolutePath],
        hostingBasePath: String?
    )?

    func generateIndexForDocumentations(
        doccArchives: [AbsolutePath],
        hostingBasePath: String?
    ) -> Self {
        generateIndexForDocumentationsCallsCount += 1
        generateIndexForDocumentationsReceivedArguments = (doccArchives, hostingBasePath)
        return self
    }
}
