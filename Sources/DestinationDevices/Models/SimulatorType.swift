import Foundation

// MARK: SimulatorType

/// An enumeration that defines the different types of simulators available for deployment.
///
/// `SimulatorType` represents various device types that can be simulated, including iPhone, iPad, Apple TV,
/// and Apple Watch.
/// Each case is associated with a raw string value for easier identification.
public enum SimulatorType: String, RawRepresentable, Sendable {
    /// Represents the iPhone simulator.
    case iPhone

    /// Represents the iPad simulator.
    case iPad

    /// Represents the Apple TV simulator.
    case appleTv

    /// Represents the Apple Watch simulator.
    case appleWatch

    /// Represents the Apple macOS Runner.
    case macOS

    /// A computed property that returns a human-readable name for the simulator type.
    ///
    /// This property returns the display-friendly name of each simulator type.
    ///
    /// - Returns: A `String` representing the simulator's name.
    public var name: String {
        switch self {
        case .iPhone:
            "iPhone"
        case .iPad:
            "iPad"
        case .appleTv:
            "Apple TV"
        case .appleWatch:
            "Apple Watch"
        case .macOS:
            "macOS"
        }
    }

    var productFamily: ProductFamily {
        switch self {
        case .iPhone:
            .iPhone
        case .iPad:
            .iPad
        case .appleTv:
            .appleTV
        case .appleWatch:
            .appleWatch
        case .macOS:
            .macOS
        }
    }
}
