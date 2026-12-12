import ExecutorCore
import Foundation
@testable import DeployKit

final class AppleAPITokenOperationMock: AppleAPITokenOperation, @unchecked Sendable {
    // MARK: - directory

    var directory: AbsolutePath

    init(directory: AbsolutePath = AbsolutePath.temporary.appending(component: "test-api-token")) {
        self.directory = directory
    }

    // MARK: - loadFastlaneAPIToken

    var loadFastlaneAPITokenThrowableError: Error?
    var loadFastlaneAPITokenCallsCount = 0
    var loadFastlaneAPITokenCalled: Bool {
        loadFastlaneAPITokenCallsCount > 0
    }

    var loadFastlaneAPITokenReturnValue: FastlaneAPITokenJSONModel!
    var loadFastlaneAPITokenClosure: (() throws -> FastlaneAPITokenJSONModel)?

    @discardableResult
    func loadFastlaneAPIToken() throws -> FastlaneAPITokenJSONModel {
        if let error = loadFastlaneAPITokenThrowableError {
            throw error
        }
        loadFastlaneAPITokenCallsCount += 1
        return try loadFastlaneAPITokenClosure.map { try $0() }
            ?? loadFastlaneAPITokenReturnValue
    }

    // MARK: - unloadFastlaneAPIToken

    var unloadFastlaneAPITokenThrowableError: Error?
    var unloadFastlaneAPITokenCallsCount = 0
    var unloadFastlaneAPITokenCalled: Bool {
        unloadFastlaneAPITokenCallsCount > 0
    }

    var unloadFastlaneAPITokenClosure: (() throws -> Void)?

    func unloadFastlaneAPIToken() throws {
        if let error = unloadFastlaneAPITokenThrowableError {
            throw error
        }
        unloadFastlaneAPITokenCallsCount += 1
        try unloadFastlaneAPITokenClosure?()
    }

    // MARK: - deleteFastlaneAPITokenFile

    var deleteFastlaneAPITokenFileThrowableError: Error?
    var deleteFastlaneAPITokenFileCallsCount = 0
    var deleteFastlaneAPITokenFileCalled: Bool {
        deleteFastlaneAPITokenFileCallsCount > 0
    }

    var deleteFastlaneAPITokenFileClosure: (() throws -> Void)?

    func deleteFastlaneAPITokenFile() throws {
        if let error = deleteFastlaneAPITokenFileThrowableError {
            throw error
        }
        deleteFastlaneAPITokenFileCallsCount += 1
        try deleteFastlaneAPITokenFileClosure?()
    }
}
