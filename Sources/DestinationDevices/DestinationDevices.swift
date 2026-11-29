import Foundation

// MARK: - Factory

/// An enumeration representing different device-related errors in the destination system.
///
/// This enum defines the errors that can occur when interacting with devices, such as when a device
/// is not found for a specified product family.
public protocol DestinationDevices: Sendable {
    /// get all devices
    /// - Returns: A list of all devices type
    func getDevices() async throws -> [DeviceType]

    /// get all devices
    /// - Returns: A list of all devices type
    func getRuntimes() async throws -> [Runtime]

    /// Retrieves the last device for a specific product family.
    ///
    /// This function queries the available devices and returns the last device in the list
    /// that matches the provided `productFamily`.
    ///
    /// - Parameter productFamily: The `ProductFamily` to search for.
    /// - Returns: The last matching `DeviceType` for the given product family.
    /// - Throws: `DestinationDevicesError.notFoundDevice` if no device matching the product family is found.
    func getLastDevice(productFamily: ProductFamily) async throws -> DeviceType

    /// Retrieves the first device for a specific product family.
    ///
    /// This function queries the available devices and returns the first device in the list
    /// that matches the provided `productFamily`.
    ///
    /// - Parameter productFamily: The `ProductFamily` to search for.
    /// - Returns: The first matching `DeviceType` for the given product family.
    /// - Throws: `DestinationDevicesError.notFoundDevice` if no device matching the product family is found.
    func getFirstDevice(productFamily: ProductFamily) async throws -> DeviceType

    /// Retrieves t runtime for a specific product family.
    ///
    /// This function queries the available runtimes and returns the first matching runtime
    /// that corresponds to the provided `productFamily`.
    ///
    /// - Parameter productFamily: The `ProductFamily` to search for.
    /// - Returns: The first matching `Runtime` for the given product family.
    /// - Throws: `DestinationDevicesError.notFoundRuntime` if no runtime matching the product family is
    /// found.
    func getFirstRuntime(productFamily: ProductFamily) async throws -> Runtime

    /// Retrieves t runtimes for a specific product family.
    ///
    /// This function queries the available runtimes and returns the first matching runtime
    /// that corresponds to the provided `productFamily`.
    ///
    /// - Parameter productFamily: The `ProductFamily` to search for.
    /// - Returns: The first matching `Array<Runtime>` for the given product family.
    /// - Throws: `DestinationDevicesError.notFoundRuntime` if no runtime matching the product family is
    /// found.
    func getRuntimes(productFamily: ProductFamily) async throws -> [Runtime]

    func getDevices(productFamily: ProductFamily) async throws -> [DeviceType]

    func getRunnerVersion() async throws -> String

    func getDevices(name: String, onlyAvailable: Bool) async throws -> Devices
}

struct DestinationDevicesDefault: DestinationDevices {
    private let service: any DevicesService

    init(service: any DevicesService) {
        self.service = service
    }

    func getDevices() async throws -> [DeviceType] {
        let results = try await service.fetchDeviceList(arguments: [])

        return results.devicetypes
    }

    func getRuntimes() async throws -> [Runtime] {
        let results = try await service.fetchDeviceList(arguments: [])

        return results.runtimes
    }

    func getLastDevice(productFamily: ProductFamily) async throws -> DeviceType {
        let devices = try await getDevices()

        let device = devices
            .last(where: { $0.productFamily == productFamily })

        guard let device else { throw DestinationDevicesError.notFoundDevice(productFamily: productFamily) }

        return device
    }

    func getFirstDevice(productFamily: ProductFamily) async throws -> DeviceType {
        let devices = try await getDevices()

        let device = devices
            .first(where: { $0.productFamily == productFamily })

        guard let device else { throw DestinationDevicesError.notFoundDevice(productFamily: productFamily) }

        return device
    }

    func getFirstRuntime(productFamily: ProductFamily) async throws -> Runtime {
        let runtimes = try await getRuntimes()

        let runtime = runtimes
            .first(where: { $0.supportedDeviceTypes.contains { $0.productFamily == productFamily
            } })

        guard let runtime else { throw DestinationDevicesError.notFoundDevice(productFamily: productFamily) }

        return runtime
    }

    func getRuntimes(productFamily: ProductFamily) async throws -> [Runtime] {
        let runtimes = try await getRuntimes()

        return runtimes
            .filter { $0.supportedDeviceTypes.contains { $0.productFamily == productFamily
            } }
    }

    func getDevices(productFamily: ProductFamily) async throws -> [DeviceType] {
        let allDevices = try await getDevices()

        return allDevices.filter { $0.productFamily == productFamily }
    }

    func getRunnerVersion() async throws -> String {
        try await service.getRunnerOsVersion()
    }

    func getDevices(name: String, onlyAvailable: Bool) async throws -> Devices {
        let arguments = [
            name
        ]

        return try await service.fetchDevices(
            arguments: arguments,
            onlyAvailable: onlyAvailable
        )
    }
}

struct DestinationDevicesLinux: DestinationDevices {
    func getDevices() throws -> [DeviceType] {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getRuntimes() throws -> [Runtime] {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getLastDevice(productFamily: ProductFamily) throws -> DeviceType {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getFirstDevice(productFamily: ProductFamily) throws -> DeviceType {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getFirstRuntime(productFamily: ProductFamily) throws -> Runtime {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getRuntimes(productFamily: ProductFamily) throws -> [Runtime] {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getDevices(productFamily: ProductFamily) throws -> [DeviceType] {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getRunnerVersion() throws -> String {
        throw DestinationDevicesError.canNotRunOnLinux
    }

    func getDevices(name: String, onlyAvailable: Bool) throws -> Devices {
        throw DestinationDevicesError.canNotRunOnLinux
    }
}

extension DestinationDevices {
    /// The device name and runtime name (e.g. `iPhone 17`, `iOS 27.1`) of the simulator `udid`, or `nil` when
    /// no
    /// simulator has that udid.
    public func simulatorNames(udid: String) async throws -> (device: String, runtime: String)? {
        let devicesByRuntime = try await getDevices(name: udid, onlyAvailable: false).devices
        for (runtimeIdentifier, devices) in devicesByRuntime {
            guard let device = devices.first(where: { $0.udid == udid }) else { continue }

            let runtime = try await getRuntimes().first { $0.identifier == runtimeIdentifier }?.name
            return (device.name, runtime ?? runtimeIdentifier)
        }
        return nil
    }
}
