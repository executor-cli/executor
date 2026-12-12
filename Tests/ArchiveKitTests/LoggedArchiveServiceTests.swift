import Foundation
import LoggingKitWrapper
import Path
import Testing
@testable import ArchiveKit

struct LoggedArchiveServiceTests {
    @Test
    func forwardsArchiveAndLogsOnlyTheOperation() async throws {
        let logger = ArchiveLogger()
        let service = LoggedArchiveService(service: ArchiveStub(), logger: logger, verbose: true)
        let path = try AbsolutePath(validating: "/secret-source")
        try await service.archive(path, into: path, named: "secret-name")

        #expect(service.extensionName == "test")
        #expect(logger.messages == ["[archive] Starting compression", "[archive] Finished compression"])
    }

    @Test
    func quietFailurePreservesTheErrorAndOmitsItsDetails() throws {
        let logger = ArchiveLogger()
        let service = LoggedArchiveService(service: ArchiveStub(), logger: logger, verbose: false)
        let path = try AbsolutePath(validating: "/secret-source")
        #expect(throws: ArchiveError.notFoundCli("secret-name")) {
            try service.unarchive(path, named: "secret-name")
        }
        #expect(logger.messages == ["[archive] Failed extraction"])
    }
}

private struct ArchiveStub: ArchiveService {
    let extensionName = "test"

    func archive(_ source: AbsolutePath, into destination: AbsolutePath, named: String) async throws {
        #expect(source == destination)
        #expect(named == "secret-name")
    }

    func unarchive(_ source: AbsolutePath, named: String) throws {
        throw ArchiveError.notFoundCli(named)
    }
}

private final class ArchiveLogger: LoggerWrapper, @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [String] = []

    var messages: [String] {
        lock.withLock { recorded }
    }

    func debug<T>(
        for _: T.Type,
        message: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {
        lock.withLock { recorded.append(String(describing: message())) }
    }

    func error<T>(
        for _: T.Type,
        message: @autoclosure () -> LoggerWrapperMessage,
        metadata _: @autoclosure () -> LoggerWrapperMetadata?,
        file _: String,
        function _: String,
        line _: UInt
    ) {
        lock.withLock { recorded.append(String(describing: message())) }
    }
}
