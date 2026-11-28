import Foundation

public struct XcodebuildList: Codable {
    public let workspace: Workspace
}

/// Type alias for an Xcode scheme name.
public typealias Scheme = String

public struct Workspace: Codable {
    public let name: String
    public let schemes: [Scheme]

    @available(*, deprecated, message: "Use XcodeWorkspaceUseCase instead")
    public func mainScheme() throws -> Scheme {
        guard schemes.contains(name) else {
            throw WorkspaceError.noMainScheme
        }

        return name
    }

    @available(*, deprecated, message: "Use XcodeWorkspaceUseCase instead")
    public func mainPackageScheme() throws -> Scheme {
        let package = "\(name)-Package"
        guard schemes.contains(package) else {
            throw WorkspaceError.noMainPackageScheme
        }

        return package
    }
}
