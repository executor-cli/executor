import Foundation

// MARK: - DeviceList

public struct DeviceList: Codable, Sendable {
    // MARK: parameters

    public let devicetypes: [DeviceType]
    public let runtimes: [Runtime]
}

// MARK: DeviceType

public struct DeviceType: Codable, Sendable {
    public let productFamily: ProductFamily
    public let bundlePath: String
    public let maxRuntimeVersion: Int
    public let maxRuntimeVersionString: String
    public let identifier: String
    public let modelIdentifier: String
    public let minRuntimeVersionString: String
    public let minRuntimeVersion: Int
    public let name: String
}

// MARK: ProductFamily

public enum ProductFamily: String, Codable, Sendable {
    case appleTV = "Apple TV"
    case appleVision = "Apple Vision"
    case appleWatch = "Apple Watch"
    case iPad
    case iPhone
    case macOS
}

// MARK: Runtime

public struct Runtime: Codable, Sendable {
    public let bundlePath: String
    public let buildversion: String
    public let platform: String
    public let runtimeRoot: String
    public let identifier: String
    public let version: String
    public let isInternal: Bool
    public let isAvailable: Bool
    public let name: String
    public let supportedDeviceTypes: [SupportedDeviceType]
}

// MARK: SupportedDeviceType

public struct SupportedDeviceType: Codable, Sendable {
    public let bundlePath: String
    public let name: String
    public let identifier: String
    public let productFamily: ProductFamily
}
