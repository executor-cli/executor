import ExecutorCore
import Foundation

// MARK: GenerateDocumentationConfigurator

protocol GenerateDocumentationConfiguratorInterface: Thenable, ArgumentConfigurator, Sendable {
    func setDefaultsArguments(for doccarchive: AbsolutePath) -> Self
    func setOutputPath(_ outputPath: AbsolutePath) throws -> Self
    func setOutputPaths(_ outputPath: AbsolutePath, for doccarchive: AbsolutePath) throws -> Self
    func setHostingBasePath(_ hostingBasePath: String?) -> Self
    func setHostingBasePath(
        using documentationParameters: XcodeBuildDocumentationParameters,
        doccarchive: AbsolutePath
    ) -> Self
    func setAdditionalSymbolGraph(inside derivedData: AbsolutePath?, enabled: Bool) -> Self
    func setConvertArguments(for doccarchive: AbsolutePath) -> Self
    func setIndex() -> Self
    func setFallbackDisplayName(for scheme: Scheme) -> Self
    func setFallbackBundleIdentifier(for scheme: Scheme) -> Self
    func setFallbackBundleVersion(for version: String) -> Self
    func setOutputDir(for doccarchive: AbsolutePath) -> Self
    func allowArbitraryCatalogDirectories() -> Self
    func enableExperimentalExternalLinkSupport() -> Self
    func build() -> [String]
}

final class GenerateDocumentationConfigurator: GenerateDocumentationConfiguratorInterface,
    @unchecked Sendable {
    var arguments: [String]

    private var fileManager: CreateFolderService

    init(
        arguments: [String] = [],
        fileManager: CreateFolderService = FileManager.default
    ) {
        self.arguments = arguments
        self.fileManager = fileManager
    }

    func setDefaultsArguments(for doccarchive: AbsolutePath) -> Self {
        then {
            $0.arguments.append("process-archive")
            $0.arguments.append("transform-for-static-hosting")
            $0.arguments.append(doccarchive.pathString)
        }
    }

    func setOutputPath(_ outputPath: AbsolutePath) throws -> Self {
        try fileManager.createDirectory(
            atPath: outputPath.pathString,
            withIntermediateDirectories: true,
            attributes: nil
        )
        return then {
            $0.arguments.append("--output-path")
            $0.arguments.append(outputPath.pathString)
        }
    }

    func setOutputPaths(_ outputPath: AbsolutePath, for doccarchive: AbsolutePath) throws -> Self {
        let _outputPath = outputPath.appending(component: doccarchive.basenameWithoutExt)
        return try setOutputPath(_outputPath)
    }

    func setHostingBasePath(_ hostingBasePath: String?) -> Self {
        guard let hostingBasePath, !hostingBasePath.isEmpty else { return self }

        return then {
            $0.arguments.append("--hosting-base-path")
            $0.arguments.append(hostingBasePath)
        }
    }

    func setHostingBasePath(
        using documentationParameters: XcodeBuildDocumentationParameters,
        doccarchive: AbsolutePath
    ) -> Self {
        var _hostingBasePath = doccarchive.basenameWithoutExt

        if let hostingBasePath = documentationParameters.hostingBasePath, !hostingBasePath.isEmpty {
            _hostingBasePath = "\(hostingBasePath)/\(_hostingBasePath)"
        }

        return setHostingBasePath(_hostingBasePath)
    }

    func setAdditionalSymbolGraph(inside derivedData: AbsolutePath?, enabled: Bool = false) -> Self {
        guard let derivedData, enabled else { return self }

        let symbolGraphsDirectoryName = XcodeBuildConstantParameter.symbolGraphsDirectoryName
            .rawValue
        return then {
            $0.arguments.append("--additional-symbol-graph-dir")
            $0.arguments.append(
                derivedData.appending(component: symbolGraphsDirectoryName).pathString
            )
        }
    }

    func setConvertArguments(for doccarchive: AbsolutePath) -> Self {
        then {
            $0.arguments.append("convert")
            $0.arguments.append(doccarchive.pathString)
        }
    }

    func setIndex() -> Self {
        then {
            $0.arguments.append("--emit-lmdb-index")
        }
    }

    func setFallbackDisplayName(for scheme: Scheme) -> Self {
        then {
            $0.arguments.append("--fallback-display-name")
            $0.arguments.append(scheme)
        }
    }

    func setFallbackBundleIdentifier(for scheme: Scheme) -> Self {
        then {
            $0.arguments.append("--fallback-bundle-identifier")
            $0.arguments.append(scheme)
        }
    }

    func setFallbackBundleVersion(for version: String) -> Self {
        then {
            $0.arguments.append("--fallback-bundle-version")
            $0.arguments.append(version)
        }
    }

    func setOutputDir(for doccarchive: AbsolutePath) -> Self {
        then {
            $0.arguments.append("--output-dir")
            $0.arguments.append(doccarchive.pathString)
        }
    }

    func allowArbitraryCatalogDirectories() -> Self {
        then {
            $0.arguments.append("--allow-arbitrary-catalog-directories")
        }
    }

    func enableExperimentalExternalLinkSupport() -> Self {
        then {
            $0.arguments.append("--enable-experimental-external-link-support")
        }
    }

    func build() -> [String] {
        arguments
    }
}
