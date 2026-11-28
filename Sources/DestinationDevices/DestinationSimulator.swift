import Foundation

// MARK: - Protocol

/// A protocol that defines the interface for working with destination simulators.
///
/// Types conforming to `DestinationSimulator` should implement methods to retrieve
/// simulator information based on the given `SimulatorType`.
public protocol DestinationSimulator: Sendable {
    /// Retrieves the simulator name or identifier for a specified simulator type.
    ///
    /// - Parameter type: The type of simulator to retrieve (e.g., iPhone, iPad).
    /// - Returns: A `String` representing the simulator name or identifier.
    /// - Throws: A `DestinationSimulatorError` if the simulator for the specified type cannot be found.
    func getSimulator(for type: SimulatorType) async throws -> String

    /// Retrieves the simulators name or identifier for a specified simulator type.
    ///
    /// - Parameter type: The type of simulator to retrieve (e.g., iPhone, iPad).
    /// - Returns: A `Array<String>` representing the simulators name or identifier.
    /// - Throws: A `DestinationSimulatorError` if the simulator for the specified type cannot be found.
    func getSimulators(for type: SimulatorType) async throws -> [String]

    /// Retrieves the simulators name or identifier for a specified simulator type and device name.
    ///
    /// - Parameter type: The type of simulator to retrieve (e.g., iPhone, iPad).
    /// - Parameter deviceName: The device name.
    /// - Parameter runtimeName: The runtime name.
    /// - Returns: A `String` representing the simulator name or identifier.
    /// - Throws: A `DestinationSimulatorError` if the simulator for the specified type cannot be found.
    func getSimulator(for type: SimulatorType, deviceName: DeviceName?, runtimeName: String?) async throws
        -> String
}

// MARK: - Default implementation

struct DestinationSimulatorDefault: DestinationSimulator, Sendable {
    private let destinationDevices: any DestinationDevices
    private let destinationRuntimes: any DestinationRuntimes

    init(
        destinationDevices: any DestinationDevices,
        destinationRuntimes: any DestinationRuntimes
    ) {
        self.destinationDevices = destinationDevices
        self.destinationRuntimes = destinationRuntimes
    }

    func getSimulator(for type: SimulatorType) async throws -> String {
        let result = try await getLastSimulatorDevice(using: type)
        return result.udid
    }

    func getSimulators(for type: SimulatorType) async throws -> [String] {
        let results = try await destinationDevices.getDevices(name: type.name, onlyAvailable: true)

        let devices = results.devices.flatMap(\.value)

        guard !devices.isEmpty else { throw DestinationSimulatorError.notFoundDevices }

        return devices.map { $0.udid }
    }

    func getSimulator(
        for type: SimulatorType,
        deviceName: DeviceName?,
        runtimeName: String?
    ) async throws -> String {
        let runtimeIdentifier = try await destinationRuntimes.getRuntimeIdentifier(
            forProductFamily: type.productFamily,
            version: runtimeName
        )

        guard type != .macOS else {
            return runtimeIdentifier
        }

        let allDevices = try await destinationDevices.getDevices(name: type.name, onlyAvailable: false)
            .devices

        // TODO: Need to do better solution
        let devices = if runtimeName != nil {
            allDevices.filter { $0.key == runtimeIdentifier }.values.flatMap { $0 }
        } else {
            allDevices.values.flatMap { $0 }
        }

        var deviceNameString = deviceName?.rawValue ?? ""

        if deviceNameString.isEmpty {
            deviceNameString = try getLastSimulatorDevice(devices: devices).name
        }

        let device = if deviceNameString.isEmpty {
            devices.first
        } else {
            devices.filter { $0.name == deviceNameString }.first
        }

        guard let device else {
            throw DestinationSimulatorError.notFoundDevice(type: type, deviceName: deviceNameString)
        }
        guard device.isAvailable else {
            throw DestinationSimulatorError.notAvailableDevice(type: type, deviceName: deviceNameString)
        }

        return device.udid
    }

    private func getLastSimulatorDevice(using type: SimulatorType) async throws -> Device {
        let results = try await destinationDevices.getDevices(name: type.name, onlyAvailable: true)

        let devices = results.devices.flatMap(\.value)

        guard !devices.isEmpty else { throw DestinationSimulatorError.notFoundDevices }

        let last = devices.first

        guard let last else { throw DestinationSimulatorError.notFoundLastDevice }

        return last
    }

    private func getLastSimulatorDevice(
        devices: [Device]
    ) throws -> Device {
        guard !devices.isEmpty else { throw DestinationSimulatorError.notFoundDevices }

        let last = devices.first

        guard let last else { throw DestinationSimulatorError.notFoundLastDevice }

        return last
    }
}

struct DestinationSimulatorLinux: DestinationSimulator, Sendable {
    func getSimulator(
        for type: SimulatorType,
        deviceName: DeviceName?,
        runtimeName: String?
    ) throws -> String {
        throw DestinationSimulatorError.notAvailableXcrun
    }

    func getSimulator(for type: SimulatorType) throws -> String {
        throw DestinationSimulatorError.notAvailableXcrun
    }

    func getSimulators(for type: SimulatorType) throws -> [String] {
        throw DestinationSimulatorError.notAvailableXcrun
    }
}
