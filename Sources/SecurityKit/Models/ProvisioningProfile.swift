import Foundation
import Path

/// Parsed view of a `.mobileprovision` or `.provisionprofile` file.
///
/// The fields surfaced here are the minimum needed by
/// ``XcodeDeploy/Deploy/DryRun`` to decide whether the local provisioning is
/// archive-ready: identity (`uuid`, `name`), targeting (`bundleIdentifier`,
/// `teamIdentifier`), and freshness (`expirationDate`). We deliberately do
/// **not** model the full plist — additional keys (entitlements,
/// devices) can be added when a real use case appears.
public struct ProvisioningProfile: Sendable, Equatable {
    public let path: AbsolutePath
    public let uuid: String
    public let name: String
    public let teamIdentifier: String?
    /// Raw application identifier entitlement, e.g. `"TEAMID.com.example.app"`.
    public let applicationIdentifier: String
    public let expirationDate: Date?
    /// DER-encoded certificates allowed to sign with this profile (`DeveloperCertificates`).
    public let developerCertificates: [Data]
    /// iOS App Store profiles exclude device lists, enterprise coverage and debugging.
    public let allowsAppStoreDistribution: Bool

    public init(
        path: AbsolutePath,
        uuid: String,
        name: String,
        teamIdentifier: String?,
        applicationIdentifier: String,
        expirationDate: Date?,
        developerCertificates: [Data] = [],
        allowsAppStoreDistribution: Bool = false
    ) {
        self.path = path
        self.uuid = uuid
        self.name = name
        self.teamIdentifier = teamIdentifier
        self.applicationIdentifier = applicationIdentifier
        self.expirationDate = expirationDate
        self.developerCertificates = developerCertificates
        self.allowsAppStoreDistribution = allowsAppStoreDistribution
    }

    /// `application-identifier` with the leading team-id prefix stripped.
    /// `"TEAMID.com.foo"` → `"com.foo"`. Returns the raw value if no `.` is found.
    public var bundleIdentifier: String {
        guard let dot = applicationIdentifier.firstIndex(of: ".") else {
            return applicationIdentifier
        }

        return String(applicationIdentifier[applicationIdentifier.index(after: dot)...])
    }

    public var isExpired: Bool {
        guard let exp = expirationDate else { return false }

        return exp < Date()
    }

    /// `true` if this profile's `bundleIdentifier` matches `bundleID`, honoring
    /// a trailing `.*` wildcard (e.g. `"com.example.*"` matches `"com.example.foo"`).
    public func matches(bundleID: String) -> Bool {
        let lhs = bundleIdentifier
        if lhs.hasSuffix(".*") {
            let prefix = String(lhs.dropLast(2))
            return bundleID == prefix || bundleID.hasPrefix("\(prefix).")
        }
        return lhs == bundleID
    }
}

extension ProvisioningProfile {
    /// Parses a plist payload already extracted from the CMS envelope (e.g. via
    /// `security cms -D -i <file>`). Pure function — used directly from tests
    /// with inline fixtures so coverage doesn't need real `.mobileprovision`
    /// files on disk.
    public static func parse(plistData: Data, path: AbsolutePath) throws -> ProvisioningProfile {
        let raw: Any
        do {
            raw = try PropertyListSerialization.propertyList(from: plistData, format: nil)
        } catch {
            throw ProvisioningProfileError.invalidPlist(path)
        }
        guard let dict = raw as? [String: Any] else {
            throw ProvisioningProfileError.invalidPlist(path)
        }
        guard let uuid = dict["UUID"] as? String,
              let name = dict["Name"] as? String,
              let entitlements = dict["Entitlements"] as? [String: Any],
              let appId = (entitlements["application-identifier"] ??
                  entitlements["com.apple.application-identifier"]) as? String,
              !appId.isEmpty
        else {
            throw ProvisioningProfileError.missingFields(path)
        }

        let team = (dict["TeamIdentifier"] as? [String])?.first
        let expiry = dict["ExpirationDate"] as? Date
        return ProvisioningProfile(
            path: path,
            uuid: uuid,
            name: name,
            teamIdentifier: team,
            applicationIdentifier: appId,
            expirationDate: expiry,
            developerCertificates: dict["DeveloperCertificates"] as? [Data] ?? [],
            allowsAppStoreDistribution: dict["ProvisionedDevices"] == nil &&
                (dict["ProvisionsAllDevices"] as? Bool ?? false) == false &&
                (entitlements["get-task-allow"] as? Bool) == false
        )
    }
}

public enum ProvisioningProfileError: Error, Equatable, Sendable, LocalizedError {
    case invalidPlist(AbsolutePath)
    case missingFields(AbsolutePath)
    case cmsDecodeFailed(AbsolutePath, message: String)

    public var errorDescription: String? {
        switch self {
        case let .invalidPlist(path):
            "Provisioning profile at \(path.pathString) does not contain a valid plist."
        case let .missingFields(path):
            "Provisioning profile at \(path.pathString) is missing UUID, Name, or application-identifier."
        case let .cmsDecodeFailed(path, message):
            "Failed to decode CMS envelope for \(path.pathString): \(message)"
        }
    }
}
