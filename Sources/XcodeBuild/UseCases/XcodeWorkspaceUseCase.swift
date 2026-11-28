import Foundation

protocol XcodeWorkspaceUseCase {
    func scheme(in workspace: Workspace) throws -> Scheme
    func mainScheme(in workspace: Workspace) throws -> Scheme
    func mainPackageScheme(in workspace: Workspace) throws -> Scheme
}

extension XcodeWorkspaceUseCase where Self == XcodeWorkspaceUseCaseDefault {
    static var `default`: XcodeWorkspaceUseCase {
        XcodeWorkspaceUseCaseDefault()
    }
}

enum XcodeWorkspaceUseCaseFactory {
    static var `default`: XcodeWorkspaceUseCase {
        XcodeWorkspaceUseCaseDefault()
    }
}

struct XcodeWorkspaceUseCaseDefault: XcodeWorkspaceUseCase {
    func scheme(in workspace: Workspace) throws -> Scheme {
        var scheme = try? mainPackageScheme(in: workspace)

        if scheme == nil {
            scheme = try? mainScheme(in: workspace)
        }

        guard let scheme else {
            throw WorkspaceError.noScheme
        }

        return scheme
    }

    func mainScheme(in workspace: Workspace) throws -> Scheme {
        guard workspace.schemes.contains(workspace.name) else {
            throw WorkspaceError.noMainScheme
        }

        return workspace.name
    }

    func mainPackageScheme(in workspace: Workspace) throws -> Scheme {
        let package = "\(workspace.name)-Package"
        guard workspace.schemes.contains(package) else {
            throw WorkspaceError.noMainPackageScheme
        }

        return package
    }
}
