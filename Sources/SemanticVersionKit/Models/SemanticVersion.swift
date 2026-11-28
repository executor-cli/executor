import ExecutorCore
import Foundation

public struct SemanticVersion: CustomStringConvertible {
    public let major: Int
    public let minor: Int?
    public let patch: Int?

    public init?(_ value: String) {
        let semanticVersion = value.split(separator: ".")
        guard semanticVersion.count >= 1 else { return nil }
        guard let first = semanticVersion[safe: 0], let major = Int(first) else { return nil }

        self.init(
            major: major,
            minor: semanticVersion[safe: 1].map { Int(String($0)) ?? 0 },
            patch: semanticVersion[safe: 2].map { Int(String($0)) ?? 0 }
        )
    }

    public init(major: Int, minor: Int?, patch: Int?) {
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    public var description: String {
        var version = "\(major)"
        if let minor {
            version += ".\(minor)"
        }
        if let patch {
            version += ".\(patch)"
        }
        return version
    }

    public func bumpMajor() -> SemanticVersion {
        SemanticVersion(major: major + 1, minor: 0, patch: 0)
    }

    public func bumpMinor() -> SemanticVersion {
        SemanticVersion(major: major, minor: minor.or(0) + 1, patch: 0)
    }

    public func bumpPatch() -> SemanticVersion {
        SemanticVersion(major: major, minor: minor, patch: patch.or(0) + 1)
    }
}

public enum BumpType: String {
    case major
    case minor
    case patch
}

extension SemanticVersion: Comparable {
    public static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major {
            return lhs.major < rhs.major
        }
        guard let lhsMinor = lhs.minor, let rhsMinor = rhs.minor else { return false }

        if lhsMinor != rhsMinor {
            return lhsMinor < rhsMinor
        }
        guard let lhsPatch = lhs.patch, let rhsPatch = rhs.patch else { return false }

        if lhsPatch != rhsPatch {
            return lhsPatch < rhsPatch
        }
        return false
    }
}
