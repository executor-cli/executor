import Foundation

// MARK: Error

/// An enumeration that defines errors related to finding destination devices in a simulator.
///
/// `DestinationSimulatorError` represents different error conditions that can occur when attempting
/// to locate devices in the simulator environment.
public enum DestinationSimulatorError: Error, Sendable {
    /// Indicates that no devices were found in the simulator.
    case notFoundDevices

    /// Indicates that no device was found for the specified product family.
    ///
    /// - Parameter productFamily: The product family (e.g., iPhone, iPad) for which no device was found.
    case notFoundDevice(productFamily: ProductFamily)

    /// Indicates that the last used device could not be found in the simulator.
    case notFoundLastDevice

    /// Indicates that the last used device could not be found in the simulator.
    case notFoundDevice(type: SimulatorType, deviceName: String)

    /// Indicates that the last used device could not be found in the simulator.
    case notAvailableDevice(type: SimulatorType, deviceName: String)

    /// Not available xcrun command line
    case notAvailableXcrun
}
