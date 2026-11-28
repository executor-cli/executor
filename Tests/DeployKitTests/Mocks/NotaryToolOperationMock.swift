import ExecutorCore
import Foundation
@testable import DeployKit

final class NotaryToolOperationMock: NotaryToolOperation, @unchecked Sendable {
    // MARK: - submit

    var submitExportFileXcodeAuthForceThrowableError: Error?
    var submitExportFileXcodeAuthForceCallsCount = 0
    var submitExportFileXcodeAuthForceCalled: Bool {
        submitExportFileXcodeAuthForceCallsCount > 0
    }

    var submitExportFileXcodeAuthForceReceivedInvocations: [(
        filePath: AbsolutePath,
        xcodeAuth: XcodeAuth,
        force: Bool
    )] = []
    var submitExportFileXcodeAuthForceReturnValue: NotarizeModel.Wait!
    var submitExportFileXcodeAuthForceClosure: ((AbsolutePath, XcodeAuth, Bool) throws -> NotarizeModel.Wait)?

    func submit(
        exportFile filePath: AbsolutePath,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) throws -> NotarizeModel.Wait {
        if let error = submitExportFileXcodeAuthForceThrowableError {
            throw error
        }
        submitExportFileXcodeAuthForceCallsCount += 1
        submitExportFileXcodeAuthForceReceivedInvocations.append((
            filePath: filePath,
            xcodeAuth: xcodeAuth,
            force: force
        ))
        return try submitExportFileXcodeAuthForceClosure.map { try $0(filePath, xcodeAuth, force) }
            ?? submitExportFileXcodeAuthForceReturnValue
    }

    // MARK: - wait

    var waitForXcodeAuthForceThrowableError: Error?
    var waitForXcodeAuthForceCallsCount = 0
    var waitForXcodeAuthForceReturnValue: NotarizeModel.Wait!

    func wait(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) throws -> NotarizeModel.Wait {
        if let error = waitForXcodeAuthForceThrowableError {
            throw error
        }
        waitForXcodeAuthForceCallsCount += 1
        return waitForXcodeAuthForceReturnValue
    }

    // MARK: - history

    var historyForXcodeAuthForceThrowableError: Error?
    var historyForXcodeAuthForceCallsCount = 0
    var historyForXcodeAuthForceReturnValue: NotarizeModel.Histories!

    func history(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) throws -> NotarizeModel.Histories {
        if let error = historyForXcodeAuthForceThrowableError {
            throw error
        }
        historyForXcodeAuthForceCallsCount += 1
        return historyForXcodeAuthForceReturnValue
    }

    // MARK: - info

    var infoForXcodeAuthForceThrowableError: Error?
    var infoForXcodeAuthForceCallsCount = 0
    var infoForXcodeAuthForceReturnValue: NotarizeModel.Info!

    func info(
        for id: String,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) throws -> NotarizeModel.Info {
        if let error = infoForXcodeAuthForceThrowableError {
            throw error
        }
        infoForXcodeAuthForceCallsCount += 1
        return infoForXcodeAuthForceReturnValue
    }

    // MARK: - log

    var logForDestinationXcodeAuthForceThrowableError: Error?
    var logForDestinationXcodeAuthForceCallsCount = 0
    var logForDestinationXcodeAuthForceReturnValue: NotarizeModel.Logging!

    func log(
        for id: String,
        destination: AbsolutePath,
        xcodeAuth: XcodeAuth,
        force: Bool
    ) throws -> NotarizeModel.Logging {
        if let error = logForDestinationXcodeAuthForceThrowableError {
            throw error
        }
        logForDestinationXcodeAuthForceCallsCount += 1
        return logForDestinationXcodeAuthForceReturnValue
    }
}
