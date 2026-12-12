import ArchiveKit
import ArgumentParser
import ExecutorCore
import LoggingKitWrapper
import SwiftPackage

struct ExportCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "export",
        abstract: "Create a new executable for the spm cli",
        discussion: "",
        subcommands: [
            SwiftBuildExecutableRunner.self
        ]
    )

    private struct OptionsSPM: ParsableArguments {
        @Option(
            help: """
            The scheme.
            You can use this cli to know what is your scheme `xcodebuild -list -json`.
            """
        )
        var scheme: String

        @Option(
            help: """
            The export archive path
            """,
            completion: .directory,
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var exportArchivePath: AbsolutePath?

        @Flag(
            help: """
            The enableClining
            """
        )
        var enableClining: Bool = false

        @Option(
            help: """
            The destination arch option. The default value is "arm64" and "x86_64", all the arch use 64 bites
            """
        )
        var archs: [String] = ["arm64", "x86_64"]

        @Option(
            help: """
            The platform type, darwin or linux. 
            The default value depend on which platform you will run the command.
            """
        )
        var platform: SwiftBuildPlatform = Self.autoDetectionPlatform

        private static var autoDetectionPlatform: SwiftBuildPlatform {
#if os(macOS)
            .darwin
#else
            .linux
#endif
        }
    }

    private struct SwiftBuildExecutableRunner: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "executable",
            abstract: "Create a new executable for the spm cli",
            discussion: ""
        )

        @Argument(
            help: """
            The marketing version to deploy. This value is used to display the version on the App Store.
            This value can be the tag of the version.
            """
        )
        var tag: String

        @Option(
            help: """
            The bundle id of the executable. Example fr.intech-consulting
            Do not put the scheme, it will be added automatically 
            """
        )
        var bundleID: String = "fr.intech-consulting"

        @OptionGroup(title: "The SPM options")
        var options: OptionsSPM

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false

        func run() async throws {
            let logger = try? LoggerWrapperFactory.makeLoggerKitForCLI(for: "swift-export", verbose: verbose)
            let runner = SwiftCliBuildRunner.Factory.makeRunnerDefault(
                swiftReleaseUseCase: SwiftCliBuildRunner.Factory.makeSwiftReleaseUseCase(
                    platform: options.platform
                ),
                archiveService: ArchiveServiceFactory.makeArchiveTarGz(verbose: verbose, logger: logger),
                printer: PrinterFactory.create(),
                defaultBundleID: bundleID,
                verbose: verbose,
                logger: logger
            )

            let parameters = SwiftCliBuildRunner.Factory.makeOptions(
                platform: options.platform,
                archs: Set(options.archs),
                scheme: options.scheme,
                tag: tag,
                exportArchivePath: options.exportArchivePath
            )

            try await runner.build(options: parameters)
        }
    }
}

extension SwiftBuildPlatform: ExpressibleByArgument {}
