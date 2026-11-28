import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

protocol XcodeBuildDocumentationRunnerArguments {
    func build(
        parameters: XcodeBuildParameters,
        platform: Platform
    ) async throws -> (args: [String], env: [String: String])

    func documentation(
        parameters: XcodeBuildParameters,
        platform: Platform
    ) async throws -> [String]
}

struct XcodeBuildDocumentationRunnerArgumentsMultiPlatform: XcodeBuildDocumentationRunnerArguments {
    private let verbose: Bool

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func build(
        parameters: XcodeBuildParameters,
        platform: Platform
    ) async throws -> (args: [String], env: [String: String]) {
        let configuratorBuild = try await XcodeBuildRunnerConfigurator()
            .setEnableClining(parameters: parameters)
            .setType(.build)
            .setProjectPath(parameters: parameters)
            .setSchemeAutomatically(parameters: parameters, verbose: verbose)
            .setConfiguration(parameters: parameters)
            .setPlatform(platform, isGeneric: .enable)
            .setDerivedData(parameters: parameters)
            .setAutomaticPackageResolution(.enable)
            .skipMacroValidation(parameters: parameters)
            .skipPackagePluginValidation(parameters: parameters)
            .setSCMProvider(.system)
            .setOtherSwiftFlags(
                forPlatform: platform,
                derivedData: parameters.derivedData,
                enableInternalAccessLevel: .disable,
                enableExperimentalFeatureLifetimes: .enable
            )
            .setArguments(parameters: parameters)
            .setVerbose(verbose)

        let buildArguments = try configuratorBuild.build()

        return (buildArguments, configuratorBuild.environments)
    }

    func documentation(parameters: XcodeBuildParameters, platform: Platform) async throws -> [String] {
        let configuratorBuild = try await XcodeBuildRunnerConfigurator()
            .setType(.documentation)
            .setProjectPath(parameters: parameters)
            .setSchemeAutomatically(parameters: parameters, verbose: verbose)
            .setConfiguration(parameters: parameters)
            .setPlatform(platform)
            .skipMacroValidation(parameters: parameters)
            .skipPackagePluginValidation(parameters: parameters)
            .setArguments(parameters: parameters)
            .setDerivedData(parameters: parameters)
            .setAutomaticPackageResolution(.enable)
            .setSCMProvider(.system)
            .setVerbose(verbose)

        return try configuratorBuild.build()
    }
}
