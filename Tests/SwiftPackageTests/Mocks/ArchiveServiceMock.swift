import ArchiveKit
import ExecutorCore
import Foundation
@testable import SwiftPackage

final class ArchiveServiceMock: ArchiveService, @unchecked Sendable {
    // MARK: - extensionName

    var extensionNameReturnValue: String = "tar.gz"
    var extensionName: String {
        extensionNameReturnValue
    }

    // MARK: - archive

    var archiveThrowableError: Error?
    var archiveCallsCount = 0
    var archiveCalled: Bool {
        archiveCallsCount > 0
    }

    var archiveReceivedInvocations: [(
        source: AbsolutePath,
        destination: AbsolutePath,
        named: String
    )] = []
    var archiveClosure: ((AbsolutePath, AbsolutePath, String) throws -> Void)?

    func archive(
        _ source: AbsolutePath,
        into destination: AbsolutePath,
        named: String
    ) throws {
        if let error = archiveThrowableError {
            throw error
        }
        archiveCallsCount += 1
        archiveReceivedInvocations.append((
            source: source,
            destination: destination,
            named: named
        ))
        try archiveClosure?(source, destination, named)
    }

    // MARK: - unarchive

    var unarchiveThrowableError: Error?
    var unarchiveCallsCount = 0
    var unarchiveCalled: Bool {
        unarchiveCallsCount > 0
    }

    var unarchiveReceivedInvocations: [(
        source: AbsolutePath,
        named: String
    )] = []
    var unarchiveClosure: ((AbsolutePath, String) throws -> Void)?

    func unarchive(
        _ source: AbsolutePath,
        named: String
    ) throws {
        if let error = unarchiveThrowableError {
            throw error
        }
        unarchiveCallsCount += 1
        unarchiveReceivedInvocations.append((
            source: source,
            named: named
        ))
        try unarchiveClosure?(source, named)
    }
}
