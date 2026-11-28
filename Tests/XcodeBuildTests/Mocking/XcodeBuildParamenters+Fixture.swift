import DestinationDevices
import Foundation
import Path
@testable import XcodeBuild

extension XcodeBuildParameters {
    static func fixture(
        scheme: String? = nil,
        projectPath: ProjectPath? = nil,
        configuration: String = "Debug",
        enableCodeCoverage: Bool = true,
        enableClining: Bool = false,
        platforms: Set<Platform> = [.iOS],
        derivedData: AbsolutePath? = nil,
        enableXcodeSummary: Bool = false,
        arguments: [String] = [],
        skipPackagePluginValidation: Bool = true,
        skipMacroValidation: Bool = true
    ) -> XcodeBuildParameters {
        XcodeBuildParameters(
            scheme: scheme,
            projectPath: projectPath,
            configuration: configuration,
            enableCodeCoverage: enableCodeCoverage,
            enableClining: enableClining,
            platforms: platforms,
            derivedData: derivedData,
            enableXcodeSummary: enableXcodeSummary,
            arguments: arguments,
            skipPackagePluginValidation: skipPackagePluginValidation,
            skipMacroValidation: skipMacroValidation
        )
    }
}
