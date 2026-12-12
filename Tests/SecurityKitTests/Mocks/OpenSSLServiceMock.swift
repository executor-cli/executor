import Foundation
import Path
@testable import SecurityKit

final class OpenSSLServiceMock: OpenSSLService, @unchecked Sendable {
    var signingCertificateResult: Result<Data, SecurityError> = .failure(.missingSigningP12)

    func signingCertificate(at file: AbsolutePath, password: String) throws -> Data {
        try signingCertificateResult.get()
    }

    // MARK: - extractCommonName(fromCer:)

    var extractCommonNameFromCerCallsCount = 0
    var extractCommonNameFromCerCalled: Bool {
        extractCommonNameFromCerCallsCount > 0
    }

    var extractCommonNameFromCerReceivedArguments: AbsolutePath?
    var extractCommonNameFromCerReceivedInvocations: [AbsolutePath] = []
    var extractCommonNameFromCerReturnValue: String!
    var extractCommonNameFromCerClosure: ((AbsolutePath) throws -> String)?
    var extractCommonNameFromCerThrowableError: Error?

    func extractCommonName(fromCer file: AbsolutePath) throws -> String {
        if let error = extractCommonNameFromCerThrowableError {
            throw error
        }
        extractCommonNameFromCerCallsCount += 1
        extractCommonNameFromCerReceivedArguments = file
        extractCommonNameFromCerReceivedInvocations.append(file)
        if let closure = extractCommonNameFromCerClosure {
            return try closure(file)
        }
        return extractCommonNameFromCerReturnValue
    }

    // MARK: - extractCommonName(fromP12:password:)

    var extractCommonNameFromP12CallsCount = 0
    var extractCommonNameFromP12Called: Bool {
        extractCommonNameFromP12CallsCount > 0
    }

    var extractCommonNameFromP12ReceivedArguments: (file: AbsolutePath, password: String)?
    var extractCommonNameFromP12ReceivedInvocations: [(file: AbsolutePath, password: String)] = []
    var extractCommonNameFromP12ReturnValue: String!
    var extractCommonNameFromP12Closure: ((AbsolutePath, String) throws -> String)?
    var extractCommonNameFromP12ThrowableError: Error?

    func extractCommonName(fromP12 file: AbsolutePath, password: String) throws -> String {
        if let error = extractCommonNameFromP12ThrowableError {
            throw error
        }
        extractCommonNameFromP12CallsCount += 1
        extractCommonNameFromP12ReceivedArguments = (file, password)
        extractCommonNameFromP12ReceivedInvocations.append((file, password))
        if let closure = extractCommonNameFromP12Closure {
            return try closure(file, password)
        }
        return extractCommonNameFromP12ReturnValue
    }

    // MARK: - encryptFile(at:password:)

    var encryptFileCallsCount = 0
    var encryptFileCalled: Bool {
        encryptFileCallsCount > 0
    }

    var encryptFileReceivedArguments: (file: AbsolutePath, password: String)?
    var encryptFileReceivedInvocations: [(file: AbsolutePath, password: String)] = []
    var encryptFileClosure: ((AbsolutePath, String) throws -> Void)?
    var encryptFileThrowableError: Error?

    func encryptFile(at file: AbsolutePath, password: String) throws {
        if let error = encryptFileThrowableError {
            throw error
        }
        encryptFileCallsCount += 1
        encryptFileReceivedArguments = (file, password)
        encryptFileReceivedInvocations.append((file, password))
        try encryptFileClosure?(file, password)
    }

    // MARK: - decryptFile(at:password:)

    var decryptFileCallsCount = 0
    var decryptFileCalled: Bool {
        decryptFileCallsCount > 0
    }

    var decryptFileReceivedArguments: (file: AbsolutePath, password: String)?
    var decryptFileReceivedInvocations: [(file: AbsolutePath, password: String)] = []
    var decryptFileClosure: ((AbsolutePath, String) throws -> Void)?
    var decryptFileThrowableError: Error?

    func decryptFile(at file: AbsolutePath, password: String) throws {
        if let error = decryptFileThrowableError {
            throw error
        }
        decryptFileCallsCount += 1
        decryptFileReceivedArguments = (file, password)
        decryptFileReceivedInvocations.append((file, password))
        try decryptFileClosure?(file, password)
    }

    // MARK: - isEncrypted(at:)

    var isEncryptedCallsCount = 0
    var isEncryptedCalled: Bool {
        isEncryptedCallsCount > 0
    }

    var isEncryptedReceivedArguments: AbsolutePath?
    var isEncryptedReceivedInvocations: [AbsolutePath] = []
    var isEncryptedReturnValue = false
    var isEncryptedClosure: ((AbsolutePath) -> Bool)?

    func isEncrypted(at file: AbsolutePath) -> Bool {
        isEncryptedCallsCount += 1
        isEncryptedReceivedArguments = file
        isEncryptedReceivedInvocations.append(file)
        return isEncryptedClosure?(file) ?? isEncryptedReturnValue
    }
}
