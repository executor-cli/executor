import ExecutorCore
import Foundation

/// File format of a provisioning profile on disk.
///
/// Both formats wrap the same underlying CMS (PKCS#7) signed plist — the
/// difference is purely the **file extension**, where the system installs it,
/// and the **filename** used when embedded inside an app bundle.
///
/// The two formats split cleanly by platform:
/// - `.mobileprovision` → iOS, iPadOS, tvOS, watchOS, visionOS  (everything that ships an `.ipa`)
/// - `.provisionprofile` → macOS (AppKit, Mac Catalyst, Designed for iPad on Mac)
///
/// The raw value is the **file extension without the leading dot**, so it
/// composes directly into URLs:
///
/// ```swift
/// let url = dir.appending(path: "\(uuid).\(format.rawValue)")
/// ```
public enum ProvisioningProfileFormat: String, CaseIterable, Sendable, Codable {
    /// `.mobileprovision` — provisioning profile for **mobile platforms**.
    ///
    /// - Platforms: iOS, iPadOS, tvOS, watchOS, visionOS
    /// - Install path: `~/Library/MobileDevice/Provisioning Profiles/{UUID}.mobileprovision`
    /// - Embedded in app bundle as: `MyApp.app/embedded.mobileprovision` (bundle root)
    ///
    /// ✅ Signs an `.ipa` for iPhone, iPad, Apple TV, Apple Watch, or Vision Pro
    /// ❌ Signs a Mac app (use `.provisionProfile`)
    case mobileProvision = "mobileprovision"

    /// `.provisionprofile` — provisioning profile for **macOS**.
    ///
    /// Covers both AppKit Mac apps and Mac Catalyst builds, regardless of whether
    /// distribution targets the Mac App Store, Developer ID, or development devices.
    ///
    /// - Platforms: macOS (AppKit), Mac Catalyst
    /// - Install path: `~/Library/MobileDevice/Provisioning Profiles/{UUID}.provisionprofile`
    ///   (Xcode 11+ unified this with the mobile profile directory)
    /// - Embedded in app bundle as: `MyApp.app/Contents/embedded.provisionprofile`
    ///   (inside `Contents/`, *not* at the bundle root)
    ///
    /// ✅ Signs a Mac `.app` for Mac App Store, Developer ID, or local development
    /// ❌ Signs an iOS / tvOS / watchOS / visionOS build (use `.mobileProvision`)
    case provisionProfile = "provisionprofile"
}

// MARK: - File system

extension ProvisioningProfileFormat {
    /// File extension including the leading dot — convenient for string concatenation.
    public var fileExtension: String {
        "\(rawValue)"
    }

    /// System directory where Xcode and `xcodebuild` look up installed profiles.
    ///
    /// Both formats share this directory since Xcode 11 — they coexist, distinguished
    /// only by file extension. Profile filenames are the profile's UUID.
    public static var systemInstallDirectory: AbsolutePath {
        AbsolutePath.xcodeProfilesDirectory
    }
}
