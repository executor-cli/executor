import DestinationDevices
import ExecutorCore
import Path
@testable import XcodeBuild

final class XcodeBuildRunnerConfiguringMock: XcodeBuildRunnerConfiguring, @unchecked Sendable {
    // MARK: - ArgumentConfigurator / EnvironmentConfigurator base properties

    var arguments: [String] = []
    var environments: [String: String] = [:]
    var verbose: Bool = false

    // MARK: - build

    var buildThrowableError: Error?
    var buildReturnValue: [String] = []

    func build() throws -> [String] {
        if let error = buildThrowableError {
            throw error
        }
        return buildReturnValue
    }

    // MARK: - Throwing setters

    var setSchemeAutomaticallyThrowableError: Error?
    var setPlatformThrowableError: Error?
    var setOtherSwiftFlagsThrowableError: Error?

    // MARK: - Chainable methods (all return self; no state mutation needed for tests)

    func setType(_ type: XcodeBuildType) -> Self {
        self
    }

    func setVerbose(_ verbose: Bool) -> Self {
        self
    }

    func setEnableClining(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func setProjectPath(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func setScheme(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func setConfiguration(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func isForTesting(forType type: XcodeBuildType, parameters: XcodeBuildParameters) -> Self {
        self
    }

    func skipPackagePluginValidation(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func skipMacroValidation(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func setArguments(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func setSigningKeychain(_ keychain: AbsolutePath?) -> Self {
        self
    }

    func setDerivedData(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func setXcodeSummary(parameters: XcodeBuildParameters) -> Self {
        self
    }

    func setAutomaticPackageResolution(_ configuratorFlag: ConfiguratorFlag) -> Self {
        self
    }

    func setSCMProvider(_ provider: SCMProvider) -> Self {
        self
    }

    func setArchivePath(
        usingName name: String,
        archivePath: AbsolutePath?,
        destination: Platform
    ) -> Self {
        self
    }

    func setExportPath(_ exportPath: AbsolutePath?, destination: Platform?) -> Self {
        self
    }

    func setExportOptionsPlist(_ exportOptionsPlistPath: AbsolutePath?) -> Self {
        self
    }

    func setShowBuildTimingSummary(_ isEnabled: ConfiguratorFlag) -> Self {
        self
    }

    func setDebug() -> Self {
        self
    }

    // MARK: - reset

    var resetCallsCount = 0

    func reset() -> Self {
        resetCallsCount += 1
        return self
    }

    // MARK: - Throwing chainable methods

    func setMainPackageScheme(parameters: XcodeBuildParameters, verbose: Bool) throws -> Self {
        if let error = setSchemeAutomaticallyThrowableError {
            throw error
        }
        return self
    }

    func setMainScheme(parameters: XcodeBuildParameters, verbose: Bool) throws -> Self {
        if let error = setSchemeAutomaticallyThrowableError {
            throw error
        }
        return self
    }

    func setSchemeAutomatically(parameters: XcodeBuildParameters, verbose: Bool) throws -> Self {
        if let error = setSchemeAutomaticallyThrowableError {
            throw error
        }
        return self
    }

    func setPlatform(_ platform: Platform, isGeneric: ConfiguratorFlag) throws -> Self {
        if let error = setPlatformThrowableError {
            throw error
        }
        return self
    }

    func setPlatforms(_ platforms: Set<Platform>, isGeneric: ConfiguratorFlag) throws -> Self {
        if let error = setPlatformThrowableError {
            throw error
        }
        return self
    }

    func setOtherSwiftFlags(
        forPlatform platform: Platform,
        derivedData: AbsolutePath?,
        enableInternalAccessLevel: ConfiguratorFlag,
        enableExperimentalFeatureLifetimes: ConfiguratorFlag
    ) throws -> Self {
        if let error = setOtherSwiftFlagsThrowableError {
            throw error
        }
        return self
    }

    func setPlatformSpecifications(_ platformSpecifications: Set<XcodePlatformSpecification>) throws -> Self {
        if let error = setPlatformThrowableError {
            throw error
        }
        return self
    }
}
