import Foundation

// MARK: - Welcome

public struct SwiftPackageModel: Codable, Sendable {
    public let dependencies: [Dependency]
    public let name: String
    public let packageKind: PackageKind
    public let platforms: [Platform]
    public let products: [Product]
    public let targets: [Target]
    public let toolsVersion: ToolsVersion
}

// MARK: - WelcomeDependency

public struct Dependency: Codable, Sendable {
    public let sourceControl: [SourceControl]
}

// MARK: - SourceControl

public struct SourceControl: Codable, Sendable {
    public let identity: String
    public let location: Location
    public let requirement: Requirement
    public let traits: [Trait]
}

// MARK: - Location

public struct Location: Codable, Sendable {
    public let remote: [Remote]
}

// MARK: - Remote

public struct Remote: Codable, Sendable {
    public let urlString: String
}

// MARK: - Requirement

public struct Requirement: Codable, Sendable {
    public let range: [Range]?
    public let exact: [String]?
}

// MARK: - Range

public struct Range: Codable, Sendable {
    public let lowerBound, upperBound: String
}

// MARK: - Trait

public struct Trait: Codable, Sendable {
    public let name: Name
}

public enum Name: String, Codable, Sendable {
    case nameDefault = "default"
}

// MARK: - PackageKind

public struct PackageKind: Codable, Sendable {
    public let root: [String]
}

// MARK: - Platform

public struct Platform: Codable, Sendable {
    public let platformName, version: String
}

// MARK: - Product

public struct Product: Codable, Sendable {
    public let name: String
    public let targets: [String]
    public let type: TypeClass
}

// MARK: - TypeClass

public struct TypeClass: Codable, Sendable {
    public let library: [Library]?
}

public enum Library: String, Codable, Sendable {
    case automatic
}

// MARK: - Target

public struct Target: Codable, Sendable {
    public let dependencies: [TargetDependency]
    public let name: String
    public let packageAccess: Bool
    public let resources: [Resource]
    public let settings: [Setting]
    public let type: TypeEnum
}

// MARK: - TargetDependency

public struct TargetDependency: Codable, Sendable {
    public let target, product, byName: [String?]?
}

// MARK: - Resource

public struct Resource: Codable, Sendable {
    public let path: String
    public let rule: Rule
}

// MARK: - Rule

public struct Rule: Codable, Sendable {
    public let copy, process: Copy?
}

// MARK: - Copy

public struct Copy: Codable, Sendable {}

// MARK: - Setting

public struct Setting: Codable, Sendable {
    public let kind: Kind
    public let tool: Tool
}

// MARK: - Kind

public struct Kind: Codable, Sendable {
    public let swiftLanguageMode: SwiftLanguageMode?
}

// MARK: - SwiftLanguageMode

public struct SwiftLanguageMode: Codable, Sendable {
    public let the0: String

    public enum CodingKeys: String, CodingKey {
        case the0 = "_0"
    }
}

public enum Tool: String, Codable, Sendable {
    case swift
}

public enum TypeEnum: String, Codable, Sendable {
    case executable
    case regular
    case test
    case macro
}

// MARK: - ToolsVersion

public struct ToolsVersion: Codable, Sendable {
    public let version: String

    public enum CodingKeys: String, CodingKey {
        case version = "_version"
    }
}
