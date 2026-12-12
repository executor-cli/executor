import ArgumentParser
import XcodeBuild

struct ExportArchive: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "exportArchive",
        abstract: "Export archive app into iPA or App using custom cli.",
        discussion: """
        This command line work for both iOS and macOS app's archive. you need run `archive` before execute this command.
        if you have a custom `exportOptionsPlist` file between iOS and macOS, you must run this cli independently for each platform.  
        """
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

    func run() async throws {
        let parameters = try XcodeBuildParametersFactory.build(
            projectPath: options.path,
            scheme: options.scheme,
            enableClining: options.enableClining,
            platforms: options.platform,
            derivedData: options.derivedData,
            archivePath: options.archivePath,
            exportArchivePath: options.exportArchivePath,
            exportOptionsPlist: options.exportOptionsPlist,
            arguments: arguments,
            output: options.output.settings
        )
        try await XcodeBuild.run(
            forType: .test,
            parameters: parameters,
            verbose: verbose,
            xcodeBuildServices: XcodeBuildServicesFactory.makeXcodeCommandForExportArchive()
        )
    }
}

struct ExportXCTRunner: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "export-xctrunner",
        abstract: "Export xctrunner aar using custom cli.",
        discussion: """
        This command line work for iOS app's archive.
        """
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
        help: """
        The archive name. can be the tag of release archive.
        """
    )
    var archiveName: String

    func run() async throws {
        let parameters = try XcodeBuildParametersFactory.build(
            projectPath: options.path,
            scheme: options.scheme,
            enableClining: options.enableClining,
            platforms: options.platform,
            derivedData: options.derivedData,
            archivePath: options.archivePath,
            exportArchivePath: options.exportArchivePath,
            exportOptionsPlist: options.exportOptionsPlist,
            arguments: arguments,
            output: options.output.settings
        )
        try await XcodeBuild.run(
            forType: .archive,
            parameters: parameters,
            verbose: verbose,
            xcodeBuildServices: XcodeBuildServicesFactory.makeXcodeCommandForExportXCTRunner()
        )

        try await XcodeBuildServicesExportXCTRunnerArchive.export(
            archiveName: archiveName,
            parameters: parameters,
            exportPath: options.exportArchivePath
        )
    }
}
