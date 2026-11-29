import Foundation

public struct XcodebuildList: Codable {
    /// The listed workspace, or the project when `xcodebuild -list` ran on a `.xcodeproj`.
    public let workspace: Workspace

    private enum CodingKeys: String, CodingKey {
        case workspace
        case project
    }

    public init(workspace: Workspace) {
        self.workspace = workspace
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.workspace = try container.decodeIfPresent(Workspace.self, forKey: .workspace)
            ?? container.decode(Workspace.self, forKey: .project)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(workspace, forKey: .workspace)
    }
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
