import Foundation

// MARK: - Device

/// A struct representing a device in the simulator or connected hardware.
///
/// `Device` contains essential properties that describe the device, such as its unique identifier (UDID),
/// availability status, type identifier, and name.
public struct Device: Codable, Sendable {
    /// The unique device identifier (UDID).
    public let udid: String

    /// A boolean indicating whether the device is available.
    public let isAvailable: Bool

    /// The identifier for the device type (e.g., iPhone, iPad).
    public let deviceTypeIdentifier: String

    /// The human-readable name of the device.
    public let name: String
}

// MARK: - Devices

/// A struct representing a collection of devices, grouped by their type identifier.
///
/// `Devices` organizes multiple `Device` instances, mapping device type identifiers
/// (e.g., iPhone, iPad) to arrays of `Device` objects.
public struct Devices: Codable, Sendable {
    /// A dictionary mapping device type identifiers (as `String`) to arrays of `Device` instances.
    public let devices: [String: [Device]]
}

/// A type-safe representation of a device name used for simulator and destination device selection.
///
/// `DeviceName` provides predefined static constants for all supported Apple device simulators,
/// including iPhones, iPads, Apple Vision Pro, and Apple TV models.
public struct DeviceName: RawRepresentable, Hashable, Codable, Sendable {
    /// The string value of the device name.
    public let rawValue: String

    /// Creates a new device name from a raw string value.
    /// - Parameter rawValue: The string representation of the device name.
    public init?(rawValue: String) {
        self.rawValue = rawValue
    }
}

// MARK: - iPhone Device Names

/// Extension providing predefined iPhone device name constants.
extension DeviceName {
    /// iPhone 17 Pro simulator.
    public static let iPhone_17_Pro = DeviceName(rawValue: "iPhone 17 Pro")
    /// iPhone 17 Pro Max simulator.
    public static let iPhone_17_Pro_Max = DeviceName(rawValue: "iPhone 17 Pro Max")
    /// iPhone Air simulator.
    public static let iPhone_Air = DeviceName(rawValue: "iPhone Air")
    /// iPhone 17 simulator.
    public static let iPhone_17 = DeviceName(rawValue: "iPhone 17")
    /// iPhone 16 Pro simulator.
    public static let iPhone_16_Pro = DeviceName(rawValue: "iPhone 16 Pro")
    /// iPhone 16 Pro Max simulator.
    public static let iPhone_16_Pro_Max = DeviceName(rawValue: "iPhone 16 Pro Max")
    /// iPhone 16e simulator.
    public static let iPhone_16e = DeviceName(rawValue: "iPhone 16e")
    /// iPhone 16 simulator.
    public static let iPhone_16 = DeviceName(rawValue: "iPhone 16")
    /// iPhone 16 Plus simulator.
    public static let iPhone_16_Plus = DeviceName(rawValue: "iPhone 16 Plus")
    /// iPhone 15 Pro simulator.
    public static let iPhone_15_Pro = DeviceName(rawValue: "iPhone 15 Pro")
    /// iPhone 15 Pro Max simulator.
    public static let iPhone_15_Pro_Max = DeviceName(rawValue: "iPhone 15 Pro Max")
    /// iPhone 15 simulator.
    public static let iPhone_15 = DeviceName(rawValue: "iPhone 15")
    /// iPhone 15 Plus simulator.
    public static let iPhone_15_Plus = DeviceName(rawValue: "iPhone 15 Plus")
    /// iPhone 14 Pro simulator.
    public static let iPhone_14_Pro = DeviceName(rawValue: "iPhone 14 Pro")
    /// iPhone 14 Pro Max simulator.
    public static let iPhone_14_Pro_Max = DeviceName(rawValue: "iPhone 14 Pro Max")
    /// iPhone 14 simulator.
    public static let iPhone_14 = DeviceName(rawValue: "iPhone 14")
    /// iPhone 14 Plus simulator.
    public static let iPhone_14_Plus = DeviceName(rawValue: "iPhone 14 Plus")
    /// iPhone SE (3rd generation) simulator.
    public static let iPhone_SE_3rd_generation = DeviceName(rawValue: "iPhone SE (3rd generation)")
    /// iPhone 13 Pro simulator.
    public static let iPhone_13_Pro = DeviceName(rawValue: "iPhone 13 Pro")
    /// iPhone 13 Pro Max simulator.
    public static let iPhone_13_Pro_Max = DeviceName(rawValue: "iPhone 13 Pro Max")
    /// iPhone 13 simulator.
    public static let iPhone_13 = DeviceName(rawValue: "iPhone 13")
    /// iPhone 13 mini simulator.
    public static let iPhone_13_mini = DeviceName(rawValue: "iPhone 13 mini")
    /// iPhone 12 Pro simulator.
    public static let iPhone_12_Pro = DeviceName(rawValue: "iPhone 12 Pro")
    /// iPhone 12 Pro Max simulator.
    public static let iPhone_12_Pro_Max = DeviceName(rawValue: "iPhone 12 Pro Max")
    /// iPhone 12 simulator.
    public static let iPhone_12 = DeviceName(rawValue: "iPhone 12")
    /// iPhone 12 mini simulator.
    public static let iPhone_12_mini = DeviceName(rawValue: "iPhone 12 mini")
    /// iPhone SE (2nd generation) simulator.
    public static let iPhone_SE_2nd_generation = DeviceName(rawValue: "iPhone SE (2nd generation)")
    /// iPhone 11 Pro simulator.
    public static let iPhone_11_Pro = DeviceName(rawValue: "iPhone 11 Pro")
    /// iPhone 11 Pro Max simulator.
    public static let iPhone_11_Pro_Max = DeviceName(rawValue: "iPhone 11 Pro Max")
    /// iPhone 11 simulator.
    public static let iPhone_11 = DeviceName(rawValue: "iPhone 11")
    /// iPhone Xʀ simulator.
    public static let iPhone_Xʀ = DeviceName(rawValue: "iPhone Xʀ")
    /// iPhone Xs simulator.
    public static let iPhone_Xs = DeviceName(rawValue: "iPhone Xs")
    /// iPhone Xs Max simulator.
    public static let iPhone_Xs_Max = DeviceName(rawValue: "iPhone Xs Max")
    /// iPhone X simulator.
    public static let iPhone_X = DeviceName(rawValue: "iPhone X")
    /// iPhone 8 simulator.
    public static let iPhone_8 = DeviceName(rawValue: "iPhone 8")
    /// iPhone 8 Plus simulator.
    public static let iPhone_8_Plus = DeviceName(rawValue: "iPhone 8 Plus")
    /// iPhone 7 simulator.
    public static let iPhone_7 = DeviceName(rawValue: "iPhone 7")
    /// iPhone 7 Plus simulator.
    public static let iPhone_7_Plus = DeviceName(rawValue: "iPhone 7 Plus")
    /// iPhone SE (1st generation) simulator.
    public static let iPhone_SE_1st_generation = DeviceName(rawValue: "iPhone SE (1st generation)")
    /// iPhone 6s simulator.
    public static let iPhone_6s = DeviceName(rawValue: "iPhone 6s")
    /// iPhone 6s Plus simulator.
    public static let iPhone_6s_Plus = DeviceName(rawValue: "iPhone 6s Plus")
    /// iPod touch (7th generation) simulator.
    public static let iPod_touch_7th_generation = DeviceName(rawValue: "iPod touch (7th generation)")
}

// MARK: - iPad Device Names

/// Extension providing predefined iPad device name constants.
extension DeviceName {
    /// iPad Pro 13-inch (M5) with 16GB RAM simulator.
    public static let iPad_Pro_13_inch_M5_16GB = DeviceName(rawValue: "iPad Pro 13-inch (M5) (16GB)")
    /// iPad Pro 13-inch (M5) simulator.
    public static let iPad_Pro_13_inch_M5 = DeviceName(rawValue: "iPad Pro 13-inch (M5)")
    /// iPad Pro 11-inch (M5) with 16GB RAM simulator.
    public static let iPad_Pro_11_inch_M5_16GB = DeviceName(rawValue: "iPad Pro 11-inch (M5) (16GB)")
    /// iPad Pro 11-inch (M5) simulator.
    public static let iPad_Pro_11_inch_M5 = DeviceName(rawValue: "iPad Pro 11-inch (M5)")
    /// iPad Pro 11-inch (M4) with 16GB RAM simulator.
    public static let iPad_Pro_11_inch_M4_16GB = DeviceName(rawValue: "iPad Pro 11-inch (M4) (16GB)")
    /// iPad Pro 11-inch (M4) simulator.
    public static let iPad_Pro_11_inch_M4 = DeviceName(rawValue: "iPad Pro 11-inch (M4)")
    /// iPad Pro 13-inch (M4) with 16GB RAM simulator.
    public static let iPad_Pro_13_inch_M4_16GB = DeviceName(rawValue: "iPad Pro 13-inch (M4) (16GB)")
    /// iPad Pro 13-inch (M4) simulator.
    public static let iPad_Pro_13_inch_M4 = DeviceName(rawValue: "iPad Pro 13-inch (M4)")
    /// iPad (A16) simulator.
    public static let iPad_A16 = DeviceName(rawValue: "iPad (A16)")
    /// iPad Air 13-inch (M3) simulator.
    public static let iPad_Air_13_inch_M3 = DeviceName(rawValue: "iPad Air 13-inch (M3)")
    /// iPad Air 11-inch (M3) simulator.
    public static let iPad_Air_11_inch_M3 = DeviceName(rawValue: "iPad Air 11-inch (M3)")
    /// iPad Air 11-inch (M2) simulator.
    public static let iPad_Air_11_inch_M2 = DeviceName(rawValue: "iPad Air 11-inch (M2)")
    /// iPad Air 13-inch (M2) simulator.
    public static let iPad_Air_13_inch_M2 = DeviceName(rawValue: "iPad Air 13-inch (M2)")
    /// iPad mini (A17 Pro) simulator.
    public static let iPad_mini_A17_Pro = DeviceName(rawValue: "iPad mini (A17 Pro)")
    /// iPad Pro (11-inch) (4th generation) with 16GB RAM simulator.
    public static let iPad_Pro_11_inch_4th_generation_16GB =
        DeviceName(rawValue: "iPad Pro (11-inch) (4th generation) (16GB)")
    /// iPad Pro (11-inch) (4th generation) simulator.
    public static let iPad_Pro_11_inch_4th_generation =
        DeviceName(rawValue: "iPad Pro (11-inch) (4th generation)")
    /// iPad Pro (12.9-inch) (6th generation) with 16GB RAM simulator.
    public static let iPad_Pro_12_9_inch_6th_generation_16GB =
        DeviceName(rawValue: "iPad Pro (12.9-inch) (6th generation) (16GB)")
    /// iPad Pro (12.9-inch) (6th generation) simulator.
    public static let iPad_Pro_12_9_inch_6th_generation =
        DeviceName(rawValue: "iPad Pro (12.9-inch) (6th generation)")
    /// iPad (10th generation) simulator.
    public static let iPad_10th_generation = DeviceName(rawValue: "iPad (10th generation)")
    /// iPad Air (5th generation) simulator.
    public static let iPad_Air_5th_generation = DeviceName(rawValue: "iPad Air (5th generation)")
    /// iPad mini (6th generation) simulator.
    public static let iPad_mini_6th_generation = DeviceName(rawValue: "iPad mini (6th generation)")
    /// iPad Pro (11-inch) (3rd generation) simulator.
    public static let iPad_Pro_11_inch_3rd_generation =
        DeviceName(rawValue: "iPad Pro (11-inch) (3rd generation)")
    /// iPad Pro (12.9-inch) (5th generation) simulator.
    public static let iPad_Pro_12_9_inch_5th_generation =
        DeviceName(rawValue: "iPad Pro (12.9-inch) (5th generation)")
    /// iPad (9th generation) simulator.
    public static let iPad_9th_generation = DeviceName(rawValue: "iPad (9th generation)")
    /// iPad Air (4th generation) simulator.
    public static let iPad_Air_4th_generation = DeviceName(rawValue: "iPad Air (4th generation)")
    /// iPad (8th generation) simulator.
    public static let iPad_8th_generation = DeviceName(rawValue: "iPad (8th generation)")
    /// iPad Air (3rd generation) simulator.
    public static let iPad_Air_3rd_generation = DeviceName(rawValue: "iPad Air (3rd generation)")
    /// iPad mini (5th generation) simulator.
    public static let iPad_mini_5th_generation = DeviceName(rawValue: "iPad mini (5th generation)")
    /// iPad Pro (11-inch) (2nd generation) simulator.
    public static let iPad_Pro_11_inch_2nd_generation =
        DeviceName(rawValue: "iPad Pro (11-inch) (2nd generation)")
    /// iPad Pro (12.9-inch) (4th generation) simulator.
    public static let iPad_Pro_12_9_inch_4th_generation =
        DeviceName(rawValue: "iPad Pro (12.9-inch) (4th generation)")
    /// iPad Pro (11-inch) (1st generation) simulator.
    public static let iPad_Pro_11_inch_1st_generation =
        DeviceName(rawValue: "iPad Pro (11-inch) (1st generation)")
    /// iPad Pro (12.9-inch) (3rd generation) simulator.
    public static let iPad_Pro_12_9_inch_3rd_generation =
        DeviceName(rawValue: "iPad Pro (12.9-inch) (3rd generation)")
    /// iPad (7th generation) simulator.
    public static let iPad_7th_generation = DeviceName(rawValue: "iPad (7th generation)")
    /// iPad Pro (10.5-inch) simulator.
    public static let iPad_Pro_10_5_inch = DeviceName(rawValue: "iPad Pro (10.5-inch)")
    /// iPad Pro (12.9-inch) (2nd generation) simulator.
    public static let iPad_Pro_12_9_inch_2nd_generation =
        DeviceName(rawValue: "iPad Pro (12.9-inch) (2nd generation)")
    /// iPad (6th generation) simulator.
    public static let iPad_6th_generation = DeviceName(rawValue: "iPad (6th generation)")
    /// iPad Pro (9.7-inch) simulator.
    public static let iPad_Pro_9_7_inch = DeviceName(rawValue: "iPad Pro (9.7-inch)")
    /// iPad Pro (12.9-inch) (1st generation) simulator.
    public static let iPad_Pro_12_9_inch_1st_generation =
        DeviceName(rawValue: "iPad Pro (12.9-inch) (1st generation)")
    /// iPad (5th generation) simulator.
    public static let iPad_5th_generation = DeviceName(rawValue: "iPad (5th generation)")
    /// iPad Air 2 simulator.
    public static let iPad_Air_2 = DeviceName(rawValue: "iPad Air 2")
    /// iPad mini 4 simulator.
    public static let iPad_mini_4 = DeviceName(rawValue: "iPad mini 4")
}

// MARK: - Apple Vision Pro Device Names

/// Extension providing predefined Apple Vision Pro device name constants.
extension DeviceName {
    /// Apple Vision Pro simulator.
    public static let Apple_Vision_Pro = DeviceName(rawValue: "Apple Vision Pro")
    /// Apple Vision Pro simulator at 2732x2048 resolution.
    public static let Apple_Vision_Pro_at_2732x2048 = DeviceName(rawValue: "Apple Vision Pro (at 2732x2048)")
}

// MARK: - Apple TV Device Names

/// Extension providing predefined Apple TV device name constants.
extension DeviceName {
    /// Apple TV 4K (3rd generation) simulator.
    public static let Apple_TV_4K_3rd_generation = DeviceName(rawValue: "Apple TV 4K (3rd generation)")
    /// Apple TV 4K (3rd generation) simulator at 1080p resolution.
    public static let Apple_TV_4K_3rd_generation_at_1080p =
        DeviceName(rawValue: "Apple TV 4K (3rd generation) (at 1080p)")
    /// Apple TV 4K (2nd generation) simulator.
    public static let Apple_TV_4K_2nd_generation = DeviceName(rawValue: "Apple TV 4K (2nd generation)")
    /// Apple TV 4K (2nd generation) simulator at 1080p resolution.
    public static let Apple_TV_4K_2nd_generation_at_1080p =
        DeviceName(rawValue: "Apple TV 4K (2nd generation) (at 1080p)")
    /// Apple TV 4K simulator.
    public static let Apple_TV_4K = DeviceName(rawValue: "Apple TV 4K")
    /// Apple TV 4K simulator at 1080p resolution.
    public static let Apple_TV_4K_at_1080p = DeviceName(rawValue: "Apple TV 4K (at 1080p)")
    /// Apple TV simulator.
    public static let Apple_TV = DeviceName(rawValue: "Apple TV")
}

// MARK: - Mac Devices

/// Extension providing predefined MacOS device name constants
/// This constant doesn't affect the ci is just indicating on which test, build code will be run.
extension DeviceName {
    /// MacBook Pro runner machine
    public static let macbook_pro = "MacBook Pro"
    /// MacBook Mini runner machine
    public static let macbook_mini = "MacBook Mini"
    /// Runner machine
    public static let runner = "Runner"
}
