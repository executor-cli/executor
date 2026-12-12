import ArgumentParser
import XcodeBuild

struct Test: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "test",
        abstract: "Test swift code using custom cli.",
        discussion: "This is a test command. can work with swift package manager or Xcode project.",
        subcommands: [
            TestSPM.self,
            TestXcode.self
        ],
        defaultSubcommand: TestXcode.self
    )
}

private struct TestXcode: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "xcode",
        abstract: "Test swift code using custom cli.",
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
            forType: .test,
            parameters: parameters,
            verbose: verbose,
            xcodeBuildServices: XcodeBuildServicesFactory.makeXcodeCommandForTest()
        )
    }
}

private struct TestSPM: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "spm",
        abstract: "Test swift code using custom cli.",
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
            forType: .test,
            parameters: parameters,
            verbose: verbose,
            xcodeBuildServices: XcodeBuildServicesFactory.makeXcodeCommandForSPMTest()
        )
    }
}
