import ArgumentParser
import ExecutorCore
import Foundation
import Path
import XcodeBuild

struct Archive: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "archive",
        abstract: "Archive iOS, macOS, iPad and watchOS application using cli.",
        discussion: "You can use this command to archive iOS, macOS, iPad and watchOS application using cli. It's possible to generate many archive if you specify an array of platforms."
    )

    @OptionGroup
    var options: XcodeArchiveOptions

    @Argument(parsing: .captureForPassthrough)
    var arguments: [String] = []

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    @OptionGroup
    var signing: SigningKeychainOptions

    func run() async throws {
        let parameters = try XcodeBuildParametersFactory.build(
            projectPath: options.path,
            scheme: options.scheme,
            enableClining: options.enableClining,
            platforms: options.platform,
            derivedData: options.derivedData,
            archivePath: options.archivePath,
            arguments: arguments,
            output: options.output.settings
        )
        try await signing.withSigningKeychain(command: "archive", verbose: verbose) { path in
            try await XcodeBuild.run(
                forType: .archive,
                parameters: parameters,
                verbose: verbose,
                xcodeBuildServices: XcodeBuildServicesFactory.makeXcodeCommandForArchive(
                    signingKeychainPath: path
                )
            )
        }
    }
}
