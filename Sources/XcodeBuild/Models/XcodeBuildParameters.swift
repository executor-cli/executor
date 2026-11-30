import DestinationDevices
import Foundation
import Path

struct XcodeBuildConstantParameter: RawRepresentable, Equatable {
    var rawValue: String
}

extension XcodeBuildConstantParameter {
    static let symbolGraphsDirectoryName = XcodeBuildConstantParameter(rawValue: "symbol-graphs")
}

public struct XcodePlatformSpecification: Sendable, Hashable {
    let platform: Platform
    let deviceName: String?
    let runtimeName: String?

    init(
        platform: Platform,
        deviceName: String? = nil,
        runtimeName: String? = nil
    ) {
        self.platform = platform
        self.deviceName = deviceName
        self.runtimeName = runtimeName
    }

    public static func `default`(
        for platform: Platform,
        deviceName: String? = nil,
        runtimeName: String? = nil
    ) -> XcodePlatformSpecification {
        XcodePlatformSpecification(
            platform: platform,
            deviceName: deviceName,
            runtimeName: runtimeName
        )
    }
}

/// Parameters for configuring Xcode build operations.
public struct XcodeBuildParameters {
    let projectPath: ProjectPath?
    let scheme: String?
    let configuration: String
    let enableCodeCoverage: Bool
    let enableClining: Bool
    let platforms: Set<Platform>
    let derivedData: AbsolutePath?
    let enableXcodeSummary: Bool
    let enableAutomaticPackageResolution: ConfiguratorFlag
    let arguments: [String]
    /// The folder where put the "archive.xcarchive"
    let archivePath: AbsolutePath?
    /// Specify the destination directory where the exported product or files, generated from an archive, will
    /// be placed.
    /// When you run an export command with `-exportPath`, you are telling the tool exactly where to save the
    /// exported output,
    /// such as an .ipa file for iOS apps or other distributable artifacts
    let exportArchivePath: AbsolutePath?
    let exportOptionsPlist: AbsolutePath?

    let skipPackagePluginValidation: Bool
    let skipMacroValidation: Bool
    /// platformSpecifications: The platform configuration contain platform and device name and device runtime
    let platformSpecifications: Set<XcodePlatformSpecification>
    let allowProvisioningUpdates: Bool
    /// How the output is printed and logged.
    let output: XcodeBuildOutputSettings

    init(
        scheme: String?,
        projectPath: ProjectPath? = nil,
        configuration: String = "Debug",
        enableCodeCoverage: Bool = true,
        enableClining: Bool = false,
        platforms: Set<Platform> = [.iOS],
        derivedData: AbsolutePath? = nil,
        archivePath: AbsolutePath? = nil,
        exportArchivePath: AbsolutePath? = nil,
        exportOptionsPlist: AbsolutePath? = nil,
        enableXcodeSummary: Bool = false,
        enableAutomaticPackageResolution: ConfiguratorFlag = .enable,
        arguments: [String] = [],
        skipPackagePluginValidation: Bool = true,
        skipMacroValidation: Bool = true,
        platformSpecifications: Set<XcodePlatformSpecification> = [.default(for: .iOS)],
        allowProvisioningUpdates: Bool = false,
        output: XcodeBuildOutputSettings = .default
    ) {
        self.output = output
        self.projectPath = projectPath
        self.scheme = scheme
        self.configuration = configuration
        self.enableCodeCoverage = enableCodeCoverage
        self.enableClining = enableClining
        self.platforms = platforms
        self.derivedData = derivedData
        self.archivePath = archivePath
        self.exportOptionsPlist = exportOptionsPlist
        self.enableXcodeSummary = enableXcodeSummary
        self.arguments = arguments
        self.skipPackagePluginValidation = skipPackagePluginValidation
        self.skipMacroValidation = skipMacroValidation
        self.enableAutomaticPackageResolution = enableAutomaticPackageResolution
        self.exportArchivePath = exportArchivePath
        self.platformSpecifications = platformSpecifications
        self.allowProvisioningUpdates = allowProvisioningUpdates
    }

    package static func `default`(
        scheme: String?,
        platforms: Set<Platform> = [.iOS],
        archivePath: AbsolutePath? = nil,
        exportArchivePath: AbsolutePath? = nil,
        exportOptionsPlist: AbsolutePath? = nil,
        enableClining: Bool = false,
        allowProvisioningUpdates: Bool = false
    ) -> XcodeBuildParameters {
        XcodeBuildParameters(
            scheme: scheme,
            enableClining: enableClining,
            platforms: platforms,
            archivePath: archivePath,
            exportArchivePath: exportArchivePath,
            exportOptionsPlist: exportOptionsPlist,
            allowProvisioningUpdates: allowProvisioningUpdates
        )
    }
}
