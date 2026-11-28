import ExecutorCore
import Path
@testable import XcodeBuild

final class GenerateDocumentationConfiguratorMock: GenerateDocumentationConfiguratorInterface,
    @unchecked Sendable {
    // MARK: - ArgumentConfigurator

    var arguments: [String] = []

    // MARK: - setDefaultsArguments

    var setDefaultsArgumentsCallsCount = 0
    var setDefaultsArgumentsReceivedDoccarchive: AbsolutePath?

    func setDefaultsArguments(for doccarchive: AbsolutePath) -> Self {
        setDefaultsArgumentsCallsCount += 1
        setDefaultsArgumentsReceivedDoccarchive = doccarchive
        return self
    }

    // MARK: - setOutputPath

    var setOutputPathThrowableError: Error?
    var setOutputPathCallsCount = 0
    var setOutputPathReceivedOutputPath: AbsolutePath?

    func setOutputPath(_ outputPath: AbsolutePath) throws -> Self {
        if let error = setOutputPathThrowableError {
            throw error
        }
        setOutputPathCallsCount += 1
        setOutputPathReceivedOutputPath = outputPath
        return self
    }

    // MARK: - setOutputPaths

    var setOutputPathsThrowableError: Error?
    var setOutputPathsCallsCount = 0

    func setOutputPaths(_ outputPath: AbsolutePath, for doccarchive: AbsolutePath) throws -> Self {
        if let error = setOutputPathsThrowableError {
            throw error
        }
        setOutputPathsCallsCount += 1
        return self
    }

    // MARK: - setHostingBasePath (String?)

    var setHostingBasePathCallsCount = 0
    var setHostingBasePathReceivedHostingBasePath: String??

    func setHostingBasePath(_ hostingBasePath: String?) -> Self {
        setHostingBasePathCallsCount += 1
        setHostingBasePathReceivedHostingBasePath = hostingBasePath
        return self
    }

    // MARK: - setHostingBasePath (documentationParameters)

    func setHostingBasePath(
        using documentationParameters: XcodeBuildDocumentationParameters,
        doccarchive: AbsolutePath
    ) -> Self {
        self
    }

    // MARK: - setAdditionalSymbolGraph

    func setAdditionalSymbolGraph(inside derivedData: AbsolutePath?, enabled: Bool) -> Self {
        self
    }

    // MARK: - setConvertArguments

    func setConvertArguments(for doccarchive: AbsolutePath) -> Self {
        self
    }

    // MARK: - setIndex

    func setIndex() -> Self {
        self
    }

    // MARK: - setFallbackDisplayName

    func setFallbackDisplayName(for scheme: Scheme) -> Self {
        self
    }

    // MARK: - setFallbackBundleIdentifier

    func setFallbackBundleIdentifier(for scheme: Scheme) -> Self {
        self
    }

    // MARK: - setFallbackBundleVersion

    func setFallbackBundleVersion(for version: String) -> Self {
        self
    }

    // MARK: - setOutputDir

    func setOutputDir(for doccarchive: AbsolutePath) -> Self {
        self
    }

    // MARK: - allowArbitraryCatalogDirectories

    func allowArbitraryCatalogDirectories() -> Self {
        self
    }

    // MARK: - enableExperimentalExternalLinkSupport

    func enableExperimentalExternalLinkSupport() -> Self {
        self
    }

    // MARK: - build

    var buildReturnValue: [String] = []

    func build() -> [String] {
        buildReturnValue
    }
}
