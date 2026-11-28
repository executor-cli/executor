import ArgumentParser
import DestinationDevices
import Path

struct XcodePlatformSpecificationOptions: ParsableArguments {
    @Option(
        help: """
        The devices type, default is iOS. You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept many device type if needed.
        """
    )
    var platform: Platform = .iOS

    @Option(
        help: """
        The device name 
        """
    )
    var deviceName: String?

    @Option(
        help: """
        The runtime name, example "iOS 26.1", "iOS 18.1" for iOS, for macOS is "26.1" or "15.3" 
        """
    )
    var runtimeName: String?
}

struct XcodeSPMBuildOptions: ParsableArguments {
    @Argument(
        help: "The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.",
        completion: .file(),
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var path: AbsolutePath?

    @Option(
        help: """
        The scheme
        """
    )
    var scheme: String?

    @Option(
        help: """
        The configuration
        """
    )
    var configuration: String = "Debug"

    @OptionGroup(
        title: "Platform specification options"
    )
    var platformSpecification: XcodePlatformSpecificationOptions

    @Option(
        help: """
        The derivedData
        """,
        completion: .directory,
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var derivedData: AbsolutePath?

    @Flag(
        help: """
        The enableCodeCoverage
        """
    )
    var enableCodeCoverage: Bool = false

    @Flag(
        help: """
        The enableClining
        """
    )
    var enableClining: Bool = false

    @Flag(
        inversion: .prefixedNo,
        help: """
        Enable automatic package resolution, this flag fix an issue with Tuist, when the project contain a local SPM dependency contain remote dependencies.
        """
    )
    var enableAutomaticPackageResolution: Bool = true
}
