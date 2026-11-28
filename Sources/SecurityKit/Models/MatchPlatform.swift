import Foundation

/// Apple OS platforms that can be provisioned.
public enum MatchPlatform: String, CaseIterable, Sendable, Codable {
    case iOS
    case iPadOS
    case tvOS
    case watchOS
    case visionOS
    case macOS
    case macCatalyst
}

extension MatchPlatform {
    public var isMac: Bool {
        self == .macOS || self == .macCatalyst
    }
}

// MARK: - Platform mapping

extension ProvisioningProfileFormat {
    /// Returns the format used to provision builds for the given platform.
    ///
    /// ```swift
    /// ProvisioningProfileFormat.forPlatform(.iOS)       // .mobileProvision
    /// ProvisioningProfileFormat.forPlatform(.macOS)     // .provisionProfile
    /// ProvisioningProfileFormat.forPlatform(.visionOS)  // .mobileProvision
    /// ```
    public static func forPlatform(_ platform: MatchPlatform) -> Self {
        switch platform {
        case .iOS, .iPadOS, .tvOS, .watchOS, .visionOS:
            .mobileProvision
        case .macOS, .macCatalyst:
            .provisionProfile
        }
    }
}

extension MatchCertType {
    public func certificateTypes(usingPlatform platform: MatchPlatform) -> [String] {
        let isMac = platform.isMac

        switch self {
        case .development:
            return isMac
                ? [
                    "apple_worldwide_developer",
                    "apple_worldwide_mac_developer",
                    "development",
                    "mac_developer"
                ]
                : ["apple_worldwide_developer", "development"]
        case .appstore:
            return isMac
                ? [
                    "apple_worldwide_distributor",
                    "distribution",
                    "mac_app_distribution",
                    "mac_installer_distribution"
                ]
                : ["apple_worldwide_distributor", "distribution"]
        case .notary:
            // Developer ID is macOS-only
            return ["apple_worldwide_notary", "developer_id_application", "developer_id_installer"]
        }
    }
}

extension MatchCertType {
    public var certificateFolder: String {
        rawValue
    }
}

extension [MatchPlatform] {
    public var profileFormats: Set<ProvisioningProfileFormat> {
        Set<ProvisioningProfileFormat>(
            map { ProvisioningProfileFormat.forPlatform($0)
            }
        )
    }
}
