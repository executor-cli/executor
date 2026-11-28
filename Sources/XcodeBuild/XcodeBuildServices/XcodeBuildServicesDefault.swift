import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation
import Path

/// XcodeBuildServices for testing app
struct XcodeBuildServicesDefault: XcodeBuildServices {
    func build(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        let configurator = try await XcodeBuildRunnerConfigurator()
            .setEnableClining(parameters: parameters)
            .setType(type)
            .setProjectPath(parameters: parameters)
            .setScheme(parameters: parameters)
            .setConfiguration(parameters: parameters)
            .setPlatforms(parameters.platforms)
            .isForTesting(forType: type, parameters: parameters)
            .skipMacroValidation(parameters: parameters)
            .skipPackagePluginValidation(parameters: parameters)
            .setAllowProvisioningUpdates(parameters.allowProvisioningUpdates)
            .setDerivedData(parameters: parameters)
            .setXcodeSummary(parameters: parameters)
            .setAutomaticPackageResolution(parameters.enableAutomaticPackageResolution)
            .setSCMProvider(.system)
            .setArguments(parameters: parameters)

        let commandArguments = try configurator.build()

        let outputHandler = try CommandShellDataHandlerFileTee(
            wrapping: CommandShellDataHandlerXcbeautify(),
            fileURL: .currentWorkingDirectory.appending(component: "xcbuild.log")
        )

        let errorHandler = try CommandShellDataHandlerFileTee(
            wrapping: CommandShellDataHandlerXcbeautify(
                preserveUnbeautifiedLines: true
            ),
            fileURL: .currentWorkingDirectory.appending(component: "xcbuild-error.log")
        )

        try await CommandRunner.stream(
            .init("/usr/bin/xcrun", arguments: commandArguments),
            outputHandler: outputHandler,
            errorHandler: errorHandler,
            verbose: verbose
        )
    }
}
