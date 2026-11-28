import ArgumentParser
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path
import SecurityKit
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

    @Option(
        name: [.customLong("keychain")],
        help: ArgumentHelp(
            "Name (without `.keychain-db`) of an existing keychain that holds the signing certs.",
            discussion: """
            When set, the keychain is unlocked and prepended to the user search list for the \
            duration of the deploy, then the original search list is restored. Use this when \
            certs were previously installed via `executor security match install --keychain <name>`. \
            When omitted, the deploy behaves exactly as before (uses the default keychain).
            """
        )
    )
    var keychain: String?

    @Option(
        name: [.customLong("keychain-password")],
        help: """
        Password for the keychain specified by --keychain. When omitted, falls back to the \
        KEY_PASSWORD environment variable. Required (via flag or env var) when --keychain is set.
        """
    )
    var keychainPassword: String?

    func run() async throws {
        let parameters = try XcodeBuildParametersFactory.build(
            projectPath: options.path,
            scheme: options.scheme,
            enableClining: options.enableClining,
            platforms: options.platform,
            derivedData: options.derivedData,
            archivePath: options.archivePath,
            arguments: arguments
        )
        let services = XcodeBuildServicesFactory.makeXcodeCommandForArchive()

        try await runWithBuildKeychain(
            parameters: parameters,
            services: services
        )
    }

    private func runWithBuildKeychain(
        parameters: XcodeBuildParameters,
        services: any XcodeBuildServices
    ) async throws {
        let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
            for: "archive",
            verbose: verbose
        )

        let keychainService = SecurityKitFactory.makeKeychainServices(
            logger: logger,
            verbose: verbose
        )

        let matchSource = try makeMatchSource(
            options: options.matchParameters,
            logger: logger,
            verbose: verbose
        )

        let openSSL = SecurityKitFactory.makeOpenSSLService(
            logger: logger,
            openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(
                logger: logger
            ),
            verbose: verbose
        )

        let matchService = MatchServicesFactory.make(
            keychainService: keychainService,
            matchSource: matchSource,
            logger: logger,
            verbose: verbose,
            openSSL: openSSL
        )

        try await XcodeBuild.run(
            forType: .archive,
            parameters: parameters,
            verbose: verbose,
            xcodeBuildServices: services
        )
    }
}
