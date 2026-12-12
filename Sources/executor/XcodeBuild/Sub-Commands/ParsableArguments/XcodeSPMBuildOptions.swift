import ArgumentParser
import DestinationDevices
import Foundation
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
    @OptionGroup(title: "Output")
    var output: XcodeBuildOutputOptions

    @Argument(
        help: "The Swift package directory (containing Package.swift). Defaults to the current directory.",
        completion: .directory,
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

    func validate() throws {
        guard let path else { return }
        guard FileManager.default.fileExists(atPath: path.appending(component: "Package.swift").pathString)
        else {
            throw ValidationError("No Package.swift in \(path.pathString)")
        }
    }

    /// xcodebuild, scheme detection and the default derived data all work on the current directory.
    func enterPackageDirectory() {
        guard let path else { return }

        FileManager.default.changeCurrentDirectoryPath(path.pathString)
    }
}
