import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation
import Path

struct XcodeBuildServicesArchive: XcodeBuildServices {
    let signingKeychainPath: AbsolutePath?

    init(signingKeychainPath: AbsolutePath? = nil) {
        self.signingKeychainPath = signingKeychainPath
    }

    func build(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        guard let scheme = parameters.scheme else {
            throw BuildInputParserError.notFoundRequiredParameter("scheme")
        }

        var commandArguments: [[String]] = []
        for platform in parameters.platforms {
            let configurator = try await XcodeBuildRunnerConfigurator()
                .setEnableClining(parameters: parameters)
                .setType(.archive)
                .setProjectPath(parameters: parameters)
                .setScheme(parameters: parameters)
                .setPlatform(platform, isGeneric: .enable)
                .setDerivedData(parameters: parameters)
                .setArguments(parameters: parameters)
                .setArchivePath(
                    usingName: scheme,
                    archivePath: parameters.archivePath,
                    destination: platform
                )
                .setShowBuildTimingSummary(.enable)
                .skipMacroValidation(parameters: parameters)
                .skipPackagePluginValidation(parameters: parameters)
                .setVerbose(verbose)
                .setSigningKeychain(signingKeychainPath)

            try commandArguments.append(configurator.build())
        }

        for arguments in commandArguments {
            try await CommandRunner.stream(
                .init("/usr/bin/xcrun", arguments: arguments),
                outputHandler: CommandShellDataHandlerXcbeautify(),
                errorHandler: CommandShellDataHandlerXcbeautify(preserveUnbeautifiedLines: true),
                verbose: verbose
            )
        }
    }
}
