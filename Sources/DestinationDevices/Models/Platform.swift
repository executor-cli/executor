import Foundation

// MARK: Platform

/// An enumeration representing different platforms for deployment and simulation.
///
/// `Platform` includes various Apple platforms such as iOS, iPad, watchOS, tvOS, and macOS. Each case
/// has an associated raw string value for easy identification and also supports mapping to corresponding
/// simulator types.
public enum Platform: String, CustomStringConvertible, Sendable {
    /// iOS platform.
    case iOS

    /// iPad platform.
    case iPadOS

    /// watchOS platform.
    case watchOS

    /// tvOS platform.
    case tvOS

    /// macOS platform.
    case macOS

    /// A computed property that returns the corresponding simulator type for the platform, if available.
    ///
    /// - Returns: A `SimulatorType` corresponding to the platform, or `nil` if no simulator is available.
    var simulator: SimulatorType {
        switch self {
        case .iOS:
            .iPhone
        case .iPadOS:
            .iPad
        case .watchOS:
            .appleWatch
        case .tvOS:
            .appleTv
        case .macOS:
            .macOS
        }
    }

    /// A computed property that returns the raw string value of the platform.
    ///
    /// - Returns: A `String` representing the platform's raw value.
    public var description: String {
        rawValue
    }

    public var sdk: String {
        switch self {
        case .iOS, .iPadOS: "iphonesimulator"
        case .macOS: "macosx"
        case .tvOS: "iphonesimulator"
        case .watchOS: "iphonesimulator"
        }
    }

    public var extensionName: [String] {
        switch self {
        case .iOS, .iPadOS, .tvOS, .watchOS: ["ipa"]
        case .macOS: ["pkg", "app"]
        }
    }
}
