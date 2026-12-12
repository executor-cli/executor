import Foundation
import RemoteFilesStorage

final class RemoteFilesStorageMock: RemoteFilesStorage, @unchecked Sendable {
    // MARK: - ls (async)

    var lsAsyncCallsCount = 0
    var lsAsyncReceivedKey: String??
    var lsAsyncReturnValue: [String] = []
    var lsAsyncThrowableError: Error?

    func ls(key: String?) async throws -> [String] {
        if let error = lsAsyncThrowableError {
            throw error
        }
        lsAsyncCallsCount += 1
        lsAsyncReceivedKey = key
        return lsAsyncReturnValue
    }

    func ls(key _: String?) throws -> [String] {
        fatalError("Sync ls not used by tests")
    }

    // MARK: - get(key:into:) async

    var getIntoAsyncCallsCount = 0
    var getIntoAsyncReceivedInvocations: [(key: String, into: String)] = []
    var getIntoAsyncThrowableError: Error?
    var getIntoAsyncClosure: ((String, String) throws -> Void)?

    func get(key: String, into: String) async throws {
        if let error = getIntoAsyncThrowableError {
            throw error
        }
        getIntoAsyncCallsCount += 1
        getIntoAsyncReceivedInvocations.append((key, into))
        try getIntoAsyncClosure?(key, into)
    }

    func get(key _: String, into _: String) throws {
        fatalError("Sync get(key:into:) not used by tests")
    }

    var getAsyncKeys: [String] = []
    var getAsyncResult: (String) throws -> Data = { Data($0.utf8) }

    func get(key: String) async throws -> Data {
        getAsyncKeys.append(key)
        return try getAsyncResult(key)
    }

    func get(key _: String) throws -> Data {
        fatalError("not used")
    }

    func put(key _: String, data _: Data, acl _: ACL?) async throws {
        fatalError("not used")
    }

    func put(key _: String, data _: Data, acl _: ACL?) throws {
        fatalError("not used")
    }

    func put(path _: String, into _: String, acl _: ACL?) throws {
        fatalError("not used")
    }

    func put(path _: String, into _: String, acl _: ACL?) async throws {
        fatalError("not used")
    }

    func delete(key _: String) throws {
        fatalError("not used")
    }

    func delete(key _: String) async throws {
        fatalError("not used")
    }

    func shutdown() async throws {}
}
