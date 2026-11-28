import Foundation

// MARK: Destination

/// An enumeration that represents different types of destinations for deployment.
///
/// `Destination` defines various target environments for deployment, such as a simulator, a specific device,
/// or a generic target.
public enum Destination: Sendable {
    /// Represents the simulator as the deployment destination.
    case simulator

    /// Represents a specific device as the deployment destination.
    ///
    /// - Parameter device: A string identifier for the device (e.g., the device's name or UUID).
    case device(String)

    /// Represents a generic deployment target, typically used when no specific device or simulator is
    /// targeted.
    case generic

    /// A computed property that checks whether the destination is generic.
    ///
    /// - Returns: `true` if the destination is `.generic`, otherwise `false`.
    public var isGeneric: Bool {
        if case .generic = self {
            return true
        }
        return false
    }
}
