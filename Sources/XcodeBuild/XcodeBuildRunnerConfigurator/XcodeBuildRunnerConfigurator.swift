import DestinationDevices
import ExecutorCore
import Foundation
import Path

enum SCMProvider: String {
    case system
    case xcode
}

/// Configuration flag
public enum ConfiguratorFlag {
    /// Disable the configuration
    case disable
    /// Enable the configuration
    case enable

    /// Create a new configuration flag with boolean value
    ///
    /// - Parameter value: The boolean value true to enable and false to disable
    public init(_ value: Bool) {
        if value == true {
            self = .enable
        } else {
            self = .disable
        }
    }

    var isEnabled: Bool {
        self == .enable
    }

    var isDisabled: Bool {
        self == .disable
    }

    var value: String {
        switch self {
        case .disable:
            "NO"
        case .enable:
            "YES"
        }
    }
}

extension Bool {
    /// The configuration value
    public var configuratorFlag: ConfiguratorFlag {
        ConfiguratorFlag(self)
    }
}

final class XcodeBuildRunnerConfigurator: XcodeBuildRunnerConfiguring {
    var arguments: [String]
    var environments: [String: String]
    var verbose: Bool

    private var isArchive = false
    private var codeSignFlags: [String] = []

    private let platformDestinationUseCase: any PlatformDestinationUseCase
    private let xcodeSchemes: any XcodeSchemes
    private let fileManager: any CreateFolderService
    private let xcodeWorkspaceUseCase: any XcodeWorkspaceUseCase

    init(
        arguments: [String] = [],
        environments: [String: String] = [:],
        platformDestinationUseCase: any PlatformDestinationUseCase = DestinationDevicesFactory
            .defaultPlatformDestinationUseCase,
        xcodeSchemes: any XcodeSchemes = XcodeSchemesFactory.make(),
        xcodeWorkspaceUseCase: any XcodeWorkspaceUseCase = XcodeWorkspaceUseCaseFactory.default,
        fileManager: any CreateFolderService = FileManager.default,
        verbose: Bool = false
    ) {
        self.arguments = ["xcodebuild"] + arguments
        self.environments = environments
        self.platformDestinationUseCase = platformDestinationUseCase
        self.xcodeSchemes = xcodeSchemes
        self.xcodeWorkspaceUseCase = xcodeWorkspaceUseCase
        self.fileManager = fileManager
        self.verbose = verbose
        if verbose {
            self.arguments += ["-verbose"]
        }
    }

    func reset() -> Self {
        then {
            $0.arguments.removeAll()
            $0.environments.removeAll()
            $0.isArchive = false
            $0.codeSignFlags.removeAll()
        }.setVerbose(verbose)
    }

    func setType(_ type: XcodeBuildType) -> Self {
        then {
            $0.isArchive = type == .archive
            $0.arguments.append(type.rawValue)
        }
    }

    func setVerbose(_ verbose: Bool) -> Self {
        self.verbose = verbose
        if verbose == false {
            if let index = arguments.firstIndex(of: "-verbose") {
                arguments.remove(at: index)
            }
            return self
        } else {
            guard !arguments.contains(where: { $0 == "-verbose" }) else { return self }

            return then {
                $0.arguments.append("-verbose")
            }
        }
    }

    func setEnableClining(parameters: XcodeBuildParameters) -> Self {
        guard parameters.enableClining else { return self }

        return then { $0.arguments.append("clean") }
    }

    func setProjectPath(parameters: XcodeBuildParameters) -> Self {
        guard let projectPath = parameters.projectPath else { return self }

        return then { $0.arguments.append(contentsOf: projectPath.arguments) }
    }

    func setScheme(
        parameters: XcodeBuildParameters
    ) -> Self {
        guard let scheme = parameters.scheme else { return self }

        return then { $0.arguments.append(contentsOf: ["-scheme", scheme]) }
    }

    func setMainPackageScheme(
        parameters: XcodeBuildParameters,
        verbose: Bool = false
    ) async throws -> Self {
        guard parameters.scheme == nil else { return setScheme(parameters: parameters) }

        let xcodeSchemes = try await xcodeSchemes.all(
            parameters.projectPath,
            verbose: verbose
        )
        let scheme = try xcodeWorkspaceUseCase.mainPackageScheme(in: xcodeSchemes)
        return then { $0.arguments.append(contentsOf: ["-scheme", scheme]) }
    }

    func setMainScheme(
        parameters: XcodeBuildParameters,
        verbose: Bool = false
    ) async throws -> Self {
        guard parameters.scheme == nil else { return setScheme(parameters: parameters) }

        let xcodeSchemes = try await xcodeSchemes.all(
            parameters.projectPath,
            verbose: verbose
        )
        let scheme = try xcodeWorkspaceUseCase.mainScheme(in: xcodeSchemes)
        return then { $0.arguments.append(contentsOf: ["-scheme", scheme]) }
    }

    func setSchemeAutomatically(
        parameters: XcodeBuildParameters,
        verbose: Bool = false
    ) async throws -> Self {
        guard parameters.scheme == nil else { return setScheme(parameters: parameters) }

        let xcodeSchemes = try await xcodeSchemes.all(
            parameters.projectPath,
            verbose: verbose
        )
        let scheme = try xcodeWorkspaceUseCase.scheme(in: xcodeSchemes)
        return then { $0.arguments.append(contentsOf: ["-scheme", scheme]) }
    }

    @available(*, deprecated, renamed: "setPlatform")
    func setPlatform(parameters: XcodeBuildParameters) async throws -> Self {
        guard let platform = parameters.platforms.first else { return self }

        let deviceString = try await platformDestinationUseCase.destination(
            forPlatform: platform,
            isGeneric: false
        )

        return then { $0.arguments.append(contentsOf: ["-destination", deviceString]) }
    }

    func setPlatform(_ platform: Platform, isGeneric: ConfiguratorFlag = .disable) async throws -> Self {
        let deviceString = try await platformDestinationUseCase.destination(
            forPlatform: platform,
            isGeneric: isGeneric.isEnabled
        )
        return then { $0.arguments.append(contentsOf: ["-destination", deviceString]) }
    }

    func setPlatforms(
        _ platforms: Set<Platform>,
        isGeneric: ConfiguratorFlag = .disable
    ) async throws -> Self {
        var _arguments: [String] = []
        for platform in platforms.sorted(by: { $0.rawValue < $1.rawValue }) {
            let deviceString = try await platformDestinationUseCase.destination(
                forPlatform: platform,
                isGeneric: isGeneric.isEnabled
            )
            _arguments.append(contentsOf: ["-destination", deviceString])
        }
        return then { $0.arguments.append(contentsOf: _arguments) }
    }

    func setConfiguration(parameters: XcodeBuildParameters) -> Self {
        guard !parameters.configuration.isEmpty else { return self }

        return then {
            $0.arguments.append(contentsOf: ["-configuration", parameters.configuration])
        }
    }

    func isForTesting(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters
    ) -> Self {
        guard type.isForTesting else { return self }

        return then {
            $0.arguments.append(
                contentsOf: [
                    "-enableCodeCoverage",
                    parameters.enableCodeCoverage ? "YES" : "NO"
                ]
            )
        }
    }

    func skipPackagePluginValidation(parameters: XcodeBuildParameters) -> Self {
        guard parameters.skipPackagePluginValidation else { return self }

        return then { $0.arguments.append("-skipPackagePluginValidation") }
    }

    func skipMacroValidation(parameters: XcodeBuildParameters) -> Self {
        guard parameters.skipMacroValidation else { return self }

        return then { $0.arguments.append("-skipMacroValidation") }
    }

    func setArguments(parameters: XcodeBuildParameters) -> Self {
        guard !parameters.arguments.isEmpty else { return self }

        return then { $0.arguments.append(contentsOf: parameters.arguments) }
    }

    func setSigningKeychain(_ keychain: AbsolutePath?) -> Self {
        then {
            $0.codeSignFlags = keychain.map { ["--keychain", "\"\($0.pathString)\""] } ?? []
        }
    }

    func build() throws -> [String] {
        guard isArchive else { return arguments }

        // Only the resolved archive keychain may supply this setting, regardless of modifier order.
        var result = arguments.filter { argument in
            argument.range(
                of: #"^\s*OTHER_CODE_SIGN_FLAGS\s*(?:\[|[+?:]?=)"#,
                options: .regularExpression
            ) == nil
        }
        if !codeSignFlags.isEmpty {
            result.append("OTHER_CODE_SIGN_FLAGS=$(inherited) \(codeSignFlags.joined(separator: " "))")
        }
        return result
    }

    func setDerivedData(parameters: XcodeBuildParameters) -> Self {
        guard let derivedData = parameters.derivedData else { return self }

        return then {
            $0.arguments.append(contentsOf: ["-derivedDataPath", derivedData.pathString])
        }
    }

    func setXcodeSummary(parameters: XcodeBuildParameters) -> Self {
        guard parameters.enableXcodeSummary else { return self }
        guard let derivedData = parameters.derivedData else { return self }

        let path = derivedData.appending(component: "xcode_summary.xcresult")
        return then { $0.arguments.append(contentsOf: ["-resultBundlePath", path.pathString]) }
    }

    func setAutomaticPackageResolution(_ configuratorFlag: ConfiguratorFlag = .disable) -> Self {
        guard configuratorFlag.isEnabled else { return self }

        return then {
            $0.arguments.append("-disableAutomaticPackageResolution")
        }
    }

    func setSCMProvider(_ provider: SCMProvider = .system) -> Self {
        then {
            $0.arguments.append("-scmProvider")
            $0.arguments.append(provider.rawValue)
        }
    }

    /// https://www.nutrient.io/blog/generating-api-documentation-for-multiple-targets-with-docc/
    /// https://simonbs.dev/posts/building-documentation-for-both-ios-and-macos-using-docc/
    /// "$(inherited)"
    ///  https://github.com/RevenueCat/purchases-ios/blob/671a415f9b03bc7845c0083c15169e9e58cd4e6c/fastlane/Fastfile#L694
    func setOtherSwiftFlags(
        forPlatform platform: Platform,
        derivedData: AbsolutePath?,
        enableInternalAccessLevel: ConfiguratorFlag = .disable,
        enableExperimentalFeatureLifetimes: ConfiguratorFlag = .disable
    ) throws -> Self {
        guard let derivedData else { return self }

        var othersSwiftFlags = [
            "-emit-symbol-graph"
        ]

        let symbolGraphsDirectoryName = XcodeBuildConstantParameter.symbolGraphsDirectoryName
            .rawValue
        let components: [String] = [symbolGraphsDirectoryName, platform.rawValue.lowercased()]
        let path = derivedData.appending(components: components).pathString
        try fileManager.createDirectory(
            atPath: path,
            withIntermediateDirectories: true,
            attributes: nil
        )

        // This is reuired to generate symbol graph for the target,
        // and the generated symbol graph will be stored in the specified directory
        // The -emit-extension-block-symbols flag is required to generate symbol graph for the extensions,
        // without this flag the symbol graph for the extensions will not be generated,
        // and it will cause the "No symbols graph found" warning in the docc compilation step
        othersSwiftFlags += ["-emit-symbol-graph-dir", path, "-emit-extension-block-symbols"]

        // This enable can generate internal method for the executable target
        // because all the structures and extensions are internal
        if enableInternalAccessLevel.isEnabled {
            othersSwiftFlags += ["-symbol-graph-minimum-access-level", "internal"]
        }

        if enableExperimentalFeatureLifetimes.isEnabled {
            // This is required to generate symbol graph for the target using Swift 5.10
            // with -enable-experimental-feature Lifetimes
            othersSwiftFlags += [
                "-enable-experimental-feature Lifetimes"
            ]
        }

        let othersSwiftFlag = "OTHER_SWIFT_FLAGS=\(othersSwiftFlags.joined(separator: " "))"

        return then {
            $0.arguments.append(othersSwiftFlag)
        }
    }

    func setArchivePath(usingName name: String, archivePath: AbsolutePath?, destination: Platform) -> Self {
        guard let archivePath else { return self }

        let component = archiveFolderName(using: name, destination: destination)
        let _archivePath = archivePath.appending(component: component)
        return then {
            $0.arguments.append("-archivePath")
            $0.arguments.append(_archivePath.pathString)
        }
    }

    func setExportPath(_ exportPath: AbsolutePath?, destination: Platform? = nil) -> Self {
        guard let exportPath else { return self }

        var _exportPath = exportPath
        if let destination {
            _exportPath = exportPath.appending(component: destination.rawValue)
        }
        return then {
            $0.arguments.append("-exportPath")
            $0.arguments.append(_exportPath.pathString)
        }
    }

    func setExportOptionsPlist(
        _ exportOptionsPlistPath: AbsolutePath?
    ) -> Self {
        guard let exportOptionsPlistPath else { return self }

        return then {
            $0.arguments.append("-exportOptionsPlist")
            $0.arguments.append(exportOptionsPlistPath.pathString)
        }
    }

    func setShowBuildTimingSummary(_ isEnabled: ConfiguratorFlag = .disable) -> Self {
        guard isEnabled.isEnabled else { return self }

        return then {
            $0.arguments.append("-showBuildTimingSummary")
        }
    }

    func setDebug() -> Self {
        then {
            $0.arguments.append("-configuration")
            $0.arguments.append("Debug")
        }
    }

    func setPlatformSpecifications(_ platformSpecifications: Set<XcodePlatformSpecification>) async throws
        -> Self {
        var _arguments: [String] = []
        for spec in platformSpecifications.sorted(by: { $0.platform.rawValue < $1.platform.rawValue }) {
            let deviceString = try await platformDestinationUseCase.destination(
                forPlatform: spec.platform,
                deviceNameString: spec.deviceName,
                runtimeName: spec.runtimeName
            )
            _arguments.append(contentsOf: ["-destination", deviceString])
        }
        return then { $0.arguments.append(contentsOf: _arguments) }
    }

    private func archiveFolderName(using name: String, destination: Platform) -> String {
        name + "_" + destination.rawValue + ".xcarchive"
    }

    func setAllowProvisioningUpdates(_ allowProvisioningUpdates: Bool) -> Self {
        if allowProvisioningUpdates {
            return then {
                $0.arguments.append("-allowProvisioningUpdates")
            }
        }
        return self
    }
}
