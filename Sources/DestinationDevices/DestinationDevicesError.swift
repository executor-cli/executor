import Foundation

// MARK: - Errors

/// An enumeration that defines errors related to locating destination devices.
///
/// `DestinationDevicesError` represents different error conditions that can occur when attempting
/// to find devices within a specific product family or in general.
public enum DestinationDevicesError: Error, Sendable {
    /// Indicates that no devices were found.
    case notFoundDevices

    /// Indicates that no device was found for the specified product family.
    ///
    /// - Parameter productFamily: The product family (e.g., iPhone, iPad) for which no device was found.
    case notFoundDevice(productFamily: ProductFamily)

    /// Not found runtimes
    case notFoundRuntimes

    /// Can't use this command on linux
    case canNotRunOnLinux
}
