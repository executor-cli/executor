import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation
import Path

struct XcodeBuildServicesExportArchive: XcodeBuildServices {
    func build(
        forType type: XcodeBuildType,
        parameters: XcodeBuildParameters,
        verbose: Bool
    ) async throws {
        guard let scheme = parameters.scheme else {
            throw BuildInputParserError.notFoundRequiredParameter("scheme")
        }

        let exportCommandArguments = try parameters.platforms.map {
            let exportConfigurator = XcodeBuildRunnerConfigurator()
                .setType(.exportArchive)
                .setArchivePath(
                    usingName: scheme,
                    archivePath: parameters.archivePath,
                    destination: $0
                )
                .setExportPath(parameters.exportArchivePath)
                .setExportOptionsPlist(parameters.exportOptionsPlist)
                .setVerbose(verbose)

            return try exportConfigurator.build()
        }

        for arguments in exportCommandArguments {
            try await CommandRunner.stream(
                .init("/usr/bin/xcrun", arguments: arguments),
                outputHandler: CommandShellDataHandlerDefault(),
                errorHandler: CommandShellDataHandlerDefault(),
                verbose: verbose
            )
        }
    }
}
