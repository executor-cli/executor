import DestinationDevices
import ExecutorCore
import Path

protocol XcodeBuildRunnerConfiguring: ArgumentConfigurator, EnvironmentConfigurator {
    var arguments: [String] { get set }
    var environments: [String: String] { get set }
    var verbose: Bool { get set }

    func setType(_ type: XcodeBuildType) -> Self
    func setVerbose(_ verbose: Bool) -> Self
    func setEnableClining(parameters: XcodeBuildParameters) -> Self
    func setProjectPath(parameters: XcodeBuildParameters) -> Self
    func setScheme(parameters: XcodeBuildParameters) -> Self
    func setMainPackageScheme(parameters: XcodeBuildParameters, verbose: Bool) async throws -> Self
    func setMainScheme(parameters: XcodeBuildParameters, verbose: Bool) async throws -> Self
    func setSchemeAutomatically(parameters: XcodeBuildParameters, verbose: Bool) async throws -> Self
    func setPlatform(_ platform: Platform, isGeneric: ConfiguratorFlag) async throws -> Self
    func setPlatforms(_ platforms: Set<Platform>, isGeneric: ConfiguratorFlag) async throws -> Self
    func setConfiguration(parameters: XcodeBuildParameters) -> Self
    func isForTesting(forType type: XcodeBuildType, parameters: XcodeBuildParameters) -> Self
    func skipPackagePluginValidation(parameters: XcodeBuildParameters) -> Self
    func skipMacroValidation(parameters: XcodeBuildParameters) -> Self
    func setArguments(parameters: XcodeBuildParameters) -> Self
    func setSigningKeychain(_ keychain: AbsolutePath?) -> Self
    func setDerivedData(parameters: XcodeBuildParameters) -> Self
    func setXcodeSummary(parameters: XcodeBuildParameters) -> Self
    func setAutomaticPackageResolution(_ configuratorFlag: ConfiguratorFlag) -> Self
    func setSCMProvider(_ provider: SCMProvider) -> Self
    func setOtherSwiftFlags(
        forPlatform platform: Platform,
        derivedData: AbsolutePath?,
        enableInternalAccessLevel: ConfiguratorFlag,
        enableExperimentalFeatureLifetimes: ConfiguratorFlag
    ) throws -> Self
    func setArchivePath(usingName name: String, archivePath: AbsolutePath?, destination: Platform) -> Self
    func setExportPath(_ exportPath: AbsolutePath?, destination: Platform?) -> Self
    func setExportOptionsPlist(_ exportOptionsPlistPath: AbsolutePath?) -> Self
    func setShowBuildTimingSummary(_ isEnabled: ConfiguratorFlag) -> Self
    func setDebug() -> Self
    func setPlatformSpecifications(_ platformSpecifications: Set<XcodePlatformSpecification>) async throws
        -> Self
    func reset() -> Self
}
