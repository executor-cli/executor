import Foundation
import Path

public protocol EncryptionService: Sendable {
    func decrypt(path: AbsolutePath, using password: String?) async throws
    func encrypt(path: AbsolutePath, using password: String?) async throws
}
