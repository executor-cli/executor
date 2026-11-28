import Foundation

public struct XcodeBuildType: RawRepresentable, Equatable {
    public var rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }
}

extension XcodeBuildType {
    /// Build action type.
    public static let build = XcodeBuildType(rawValue: "build")
    /// Test action type.
    public static let test = XcodeBuildType(rawValue: "test")
    /// Documentation build action type.
    public static let documentation = XcodeBuildType(rawValue: "docbuild")
    /// Archive action type.
    public static let archive = XcodeBuildType(rawValue: "archive")
    /// Test without building action type.
    public static let testWithoutBuilding = XcodeBuildType(rawValue: "test-without-building")
    /// Export archive action type.
    public static let exportArchive = XcodeBuildType(rawValue: "-exportArchive")
    /// Build for testing action type.
    public static let buildForTesting = XcodeBuildType(rawValue: "build-for-testing")
}

extension XcodeBuildType {
    var isForTesting: Bool {
        switch self {
        case .test, .testWithoutBuilding:
            true
        default:
            false
        }
    }
}
