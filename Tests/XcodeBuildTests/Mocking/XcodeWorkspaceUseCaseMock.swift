import Foundation
@testable import XcodeBuild

final class XcodeWorkspaceUseCaseMock: XcodeWorkspaceUseCase, @unchecked Sendable {
    // MARK: - scheme

    var schemeInThrowableError: Error?
    var schemeInCallsCount = 0
    var schemeInCalled: Bool {
        schemeInCallsCount > 0
    }

    var schemeInReceivedWorkspace: Workspace?
    var schemeInReceivedInvocations: [Workspace] = []
    var schemeInReturnValue: Scheme!
    var schemeInClosure: ((Workspace) throws -> Scheme)?

    func scheme(in workspace: Workspace) throws -> Scheme {
        if let error = schemeInThrowableError {
            throw error
        }
        schemeInCallsCount += 1
        schemeInReceivedWorkspace = workspace
        schemeInReceivedInvocations.append(workspace)
        return try schemeInClosure.map { try $0(workspace) } ?? schemeInReturnValue
    }

    // MARK: - mainScheme

    var mainSchemeInThrowableError: Error?
    var mainSchemeInCallsCount = 0
    var mainSchemeInCalled: Bool {
        mainSchemeInCallsCount > 0
    }

    var mainSchemeInReceivedWorkspace: Workspace?
    var mainSchemeInReceivedInvocations: [Workspace] = []
    var mainSchemeInReturnValue: Scheme!
    var mainSchemeInClosure: ((Workspace) throws -> Scheme)?

    func mainScheme(in workspace: Workspace) throws -> Scheme {
        if let error = mainSchemeInThrowableError {
            throw error
        }
        mainSchemeInCallsCount += 1
        mainSchemeInReceivedWorkspace = workspace
        mainSchemeInReceivedInvocations.append(workspace)
        return try mainSchemeInClosure.map { try $0(workspace) } ?? mainSchemeInReturnValue
    }

    // MARK: - mainPackageScheme

    var mainPackageSchemeInThrowableError: Error?
    var mainPackageSchemeInCallsCount = 0
    var mainPackageSchemeInCalled: Bool {
        mainPackageSchemeInCallsCount > 0
    }

    var mainPackageSchemeInReceivedWorkspace: Workspace?
    var mainPackageSchemeInReceivedInvocations: [Workspace] = []
    var mainPackageSchemeInReturnValue: Scheme!
    var mainPackageSchemeInClosure: ((Workspace) throws -> Scheme)?

    func mainPackageScheme(in workspace: Workspace) throws -> Scheme {
        if let error = mainPackageSchemeInThrowableError {
            throw error
        }
        mainPackageSchemeInCallsCount += 1
        mainPackageSchemeInReceivedWorkspace = workspace
        mainPackageSchemeInReceivedInvocations.append(workspace)
        return try mainPackageSchemeInClosure.map { try $0(workspace) } ?? mainPackageSchemeInReturnValue
    }
}
