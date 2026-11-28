import Foundation
import Path
@testable import SecurityKit

final class EncryptionServiceMock: EncryptionService, @unchecked Sendable {
    var decryptCallsCount = 0
    var decryptReceivedInvocations: [(path: AbsolutePath, password: String?)] = []
    var decryptThrowableError: Error?

    func decrypt(path: AbsolutePath, using password: String?) throws {
        if let error = decryptThrowableError {
            throw error
        }
        decryptCallsCount += 1
        decryptReceivedInvocations.append((path, password))
    }

    var encryptCallsCount = 0
    var encryptReceivedInvocations: [(path: AbsolutePath, password: String?)] = []
    var encryptThrowableError: Error?

    func encrypt(path: AbsolutePath, using password: String?) throws {
        if let error = encryptThrowableError {
            throw error
        }
        encryptCallsCount += 1
        encryptReceivedInvocations.append((path, password))
    }
}
