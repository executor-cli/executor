import ArgumentParser
import XcodeBuild

struct Build: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "build",
        abstract: "Build swift code without running the tests.",
        discussion: "Works with a swift package (spm) or an Xcode project/workspace (xcode).",
        subcommands: [
            BuildSPM.self,
            BuildXcode.self
        ],
        defaultSubcommand: BuildXcode.self
    )
}

private struct BuildXcode: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "xcode",
        abstract: "Build swift code without running the tests.",
        discussion: ""
    )

    @OptionGroup
    var options: XcodeBuildOptions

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
            configuration: options.configuration,
            enableCodeCoverage: options.enableCodeCoverage,
            enableClining: options.enableClining,
            enableAutomaticPackageResolution: options.enableAutomaticPackageResolution.configuratorFlag,
            platforms: options.platform,
            derivedData: options.derivedData,
            allowProvisioningUpdates: options.allowProvisioningUpdates,
            arguments: options.arguments,
            output: options.output.settings
        )
        try await XcodeBuild.run(
            forType: .build,
            parameters: parameters,
            verbose: verbose,
            xcodeBuildServices: XcodeBuildServicesFactory.makeXcodeCommandForTest()
        )
    }
}

private struct BuildSPM: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "spm",
        abstract: "Build swift code without running the tests.",
        discussion: ""
    )

    @OptionGroup
    var options: XcodeSPMBuildOptions

    @Argument(parsing: .captureForPassthrough)
    var arguments: [String] = []

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    func run() async throws {
        options.enterPackageDirectory()
        let parameters = XcodeBuildParametersFactory.buildForSPM(
            scheme: options.scheme,
            configuration: options.configuration,
            enableCodeCoverage: options.enableCodeCoverage,
            enableClining: options.enableClining,
            derivedData: options.derivedData,
            arguments: arguments,
            platformSpecifications: [
                .default(
                    for: options.platformSpecification.platform,
                    deviceName: options.platformSpecification.deviceName,
                    runtimeName: options.platformSpecification.runtimeName
                )
            ],
            output: options.output.settings
        )
        try await XcodeBuild.run(
            forType: .build,
            parameters: parameters,
            verbose: verbose,
            xcodeBuildServices: XcodeBuildServicesFactory.makeXcodeCommandForSPMTest()
        )
    }
}
