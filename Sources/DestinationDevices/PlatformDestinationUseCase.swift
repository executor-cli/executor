import Foundation

/// A use case for generating platform destination strings for Xcode build operations.
public protocol PlatformDestinationUseCase {
    /// Generates a destination string for the platform, either generic or specific to a simulator.
    ///
    /// This method generates a destination string based on whether the destination is generic or tied to a
    /// specific simulator.
    /// If `generic` is set to `true`, a generic platform string is returned. If the platform has an
    /// associated simulator, the simulator ID is fetched
    /// using the provided `DestinationSimulator` instance.
    ///
    /// - Parameters:
    ///   - platform: The platform model type
    ///   - idGeneric: A boolean indicating whether the destination should be generic. Defaults to `false`.
    /// needed.
    /// - Throws: `DestinationSimulatorError` if a simulator ID cannot be retrieved for the platform.
    /// - Returns: A `String` representing the destination, either generic or simulator-specific.
    func destination(
        forPlatform platform: Platform,
        isGeneric: Bool
    ) async throws -> String

    /// Generates a destination string for the platform, either generic or specific to a simulator.
    ///
    /// This method generates a destination string based on whether the destination is generic or tied to a
    /// specific simulator.
    /// If `generic` is set to `true`, a generic platform string is returned. If the platform has an
    /// associated simulator, the simulator ID is fetched
    /// using the provided `DestinationSimulator` instance.
    ///
    /// - Parameters:
    ///   - platform: The platform model type
    ///   - deviceName: The device name that need to get the uuid
    ///   - runtimeName: The runtime name
    /// needed.
    /// - Throws: `DestinationSimulatorError` if a simulator ID cannot be retrieved for the platform.
    /// - Returns: A `String` representing the destination, either generic or simulator-specific.
    func destination(
        forPlatform platform: Platform,
        deviceName: DeviceName?,
        runtimeName: String?
    ) async throws -> String
}

extension PlatformDestinationUseCase {
    /// Resolves the Xcode destination string from a raw device name string, converting it to a `DeviceName`
    /// first.
    /// - Parameters:
    ///   - platform: Target platform.
    ///   - deviceNameString: Raw device name, or `nil` to pick the first available device.
    ///   - runtimeName: Runtime filter, or `nil` for the latest.
    public func destination(
        forPlatform platform: Platform,
        deviceNameString: String?,
        runtimeName: String?
    ) async throws -> String {
        let deviceName = deviceNameString.map { DeviceName(rawValue: String($0)) }
        return try await destination(
            forPlatform: platform,
            deviceName: deviceName ?? nil,
            runtimeName: runtimeName
        )
    }
}

struct PlatformDestinationUseCaseDefault: PlatformDestinationUseCase {
    private let destinationSimulator: any DestinationSimulator

    init(destinationSimulator: any DestinationSimulator) {
        self.destinationSimulator = destinationSimulator
    }

    func destination(
        forPlatform platform: Platform,
        isGeneric: Bool
    ) async throws -> String {
        if isGeneric {
            return "generic/platform=\(platform.rawValue)"
        } else if platform.simulator != .macOS {
            let id = try await destinationSimulator.getSimulator(for: platform.simulator)
            return "id=\(id)"
        } else {
            return "platform=macOS"
        }
    }

    func destination(
        forPlatform platform: Platform,
        deviceName: DeviceName?,
        runtimeName: String?
    ) async throws -> String {
        let id = try await destinationSimulator.getSimulator(
            for: platform.simulator,
            deviceName: deviceName,
            runtimeName: runtimeName
        )

        let prefix = platform == .macOS ? "platform=" : "id="
        return prefix + id
    }
}
