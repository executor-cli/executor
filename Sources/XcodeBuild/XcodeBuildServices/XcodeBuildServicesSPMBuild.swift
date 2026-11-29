import CommandLineKit
import DestinationDevices
import ExecutorCore
import Files
import Foundation
import Path

struct XcodeBuildServicesSPMBuild: XcodeBuildServices {
    func build(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        for platform in parameters.platforms {
            let configurator = try await XcodeBuildRunnerConfigurator()
                .setEnableClining(parameters: parameters)
                .setType(type)
                .setProjectPath(parameters: parameters)
                .setSchemeAutomatically(parameters: parameters, verbose: verbose)
                .setConfiguration(parameters: parameters)
                .setPlatformSpecifications(parameters.platformSpecifications)
                .isForTesting(forType: type, parameters: parameters)
                .skipMacroValidation(parameters: parameters)
                .skipPackagePluginValidation(parameters: parameters)
                .setDerivedData(parameters: parameters)
                .setAutomaticPackageResolution(parameters.enableAutomaticPackageResolution)
                .setSCMProvider(.system)
                .setArguments(parameters: parameters)
                .setVerbose(verbose)

            let commandArguments = try configurator.build()

            try await CommandRunner.stream(
                .init("/usr/bin/xcrun", arguments: commandArguments),
                outputHandler: CommandShellDataHandlerXcbeautify(),
                errorHandler: CommandShellDataHandlerXcbeautify(preserveUnbeautifiedLines: true),
                verbose: verbose
            )
        }
    }
}
