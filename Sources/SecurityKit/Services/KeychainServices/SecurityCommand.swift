import Foundation

public protocol SecurityCommand: Sendable {
    func runSecurity(using parameters: [String]) async throws
    func runSecurityReturnString(using parameters: [String]) async throws -> String
    func runSecurityReturnStrings(using parameters: [String]) async throws -> [String]
}
