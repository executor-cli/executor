import Foundation

public protocol OpenSSLCommand: Sendable {
    func runOpenSSL(using parameters: [String]) async throws
}
