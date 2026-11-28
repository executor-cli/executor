import Foundation
@testable import DeployKit
@testable import SecurityKit

final class SecurityFindIdentityUseCaseMock: SecurityFindIdentityUseCase, @unchecked Sendable {
    // MARK: - getDeveloperIDApplication

    var getDeveloperIDApplicationThrowableError: Error?
    var getDeveloperIDApplicationCallsCount = 0
    var getDeveloperIDApplicationCalled: Bool {
        getDeveloperIDApplicationCallsCount > 0
    }

    var getDeveloperIDApplicationReturnValue: String!
    var getDeveloperIDApplicationClosure: (() throws -> String)?

    func getDeveloperIDApplication() throws -> String {
        if let error = getDeveloperIDApplicationThrowableError {
            throw error
        }
        getDeveloperIDApplicationCallsCount += 1
        return try getDeveloperIDApplicationClosure.map { try $0() }
            ?? getDeveloperIDApplicationReturnValue
    }

    // MARK: - getDeveloperIDInstaller

    var getDeveloperIDInstallerThrowableError: Error?
    var getDeveloperIDInstallerCallsCount = 0
    var getDeveloperIDInstallerCalled: Bool {
        getDeveloperIDInstallerCallsCount > 0
    }

    var getDeveloperIDInstallerReturnValue: String!
    var getDeveloperIDInstallerClosure: (() throws -> String)?

    func getDeveloperIDInstaller() throws -> String {
        if let error = getDeveloperIDInstallerThrowableError {
            throw error
        }
        getDeveloperIDInstallerCallsCount += 1
        return try getDeveloperIDInstallerClosure.map { try $0() }
            ?? getDeveloperIDInstallerReturnValue
    }
}
