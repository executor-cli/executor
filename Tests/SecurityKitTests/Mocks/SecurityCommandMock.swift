import Foundation
@testable import SecurityKit

/// Mock for `SecurityCommand`, the thin wrapper around the `security` CLI. Records every
/// invocation per entry point so tests can assert exact argument assembly, and lets the
/// caller drive return values / errors via the typed `*Closure` / `*ReturnValue` fields.
final class SecurityCommandMock: SecurityCommand, @unchecked Sendable {
    // MARK: - runSecurity

    var runSecurityUsingThrowableError: Error?
    var runSecurityUsingCallsCount = 0
    var runSecurityUsingReceivedInvocations: [[String]] = []
    var runSecurityUsingClosure: (([String]) throws -> Void)?

    func runSecurity(using parameters: [String]) throws {
        runSecurityUsingCallsCount += 1
        runSecurityUsingReceivedInvocations.append(parameters)
        if let error = runSecurityUsingThrowableError {
            throw error
        }
        try runSecurityUsingClosure?(parameters)
    }

    // MARK: - runSecurityReturnString

    var runSecurityReturnStringUsingThrowableError: Error?
    var runSecurityReturnStringUsingCallsCount = 0
    var runSecurityReturnStringUsingReceivedInvocations: [[String]] = []
    var runSecurityReturnStringUsingReturnValue: String = ""
    var runSecurityReturnStringUsingClosure: (([String]) throws -> String)?

    func runSecurityReturnString(using parameters: [String]) throws -> String {
        runSecurityReturnStringUsingCallsCount += 1
        runSecurityReturnStringUsingReceivedInvocations.append(parameters)
        if let error = runSecurityReturnStringUsingThrowableError {
            throw error
        }
        return try runSecurityReturnStringUsingClosure.map { try $0(parameters) }
            ?? runSecurityReturnStringUsingReturnValue
    }

    // MARK: - runSecurityReturnStrings

    var runSecurityReturnStringsUsingThrowableError: Error?
    var runSecurityReturnStringsUsingCallsCount = 0
    var runSecurityReturnStringsUsingReceivedInvocations: [[String]] = []
    var runSecurityReturnStringsUsingReturnValue: [String] = []
    var runSecurityReturnStringsUsingClosure: (([String]) throws -> [String])?

    func runSecurityReturnStrings(using parameters: [String]) throws -> [String] {
        runSecurityReturnStringsUsingCallsCount += 1
        runSecurityReturnStringsUsingReceivedInvocations.append(parameters)
        if let error = runSecurityReturnStringsUsingThrowableError {
            throw error
        }
        return try runSecurityReturnStringsUsingClosure.map { try $0(parameters) }
            ?? runSecurityReturnStringsUsingReturnValue
    }
}
