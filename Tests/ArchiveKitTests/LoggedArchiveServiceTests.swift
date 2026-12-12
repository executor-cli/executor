import Foundation
import LoggerKit
import LoggingKitWrapper
import Path
import Testing
@testable import ArchiveKit

struct LoggedArchiveServiceTests {
    @Test
    func logsOnlyOperationNamesAndPreservesFailures() async throws {
        let destination = ArchiveDestination()
        let logger = try LoggerWrapperFactory.makeLoggerKit(for: "archive-test", destinations: [destination])
        let service = LoggedArchiveService(service: ArchiveStub(), logger: logger, verbose: true)
        let path = try AbsolutePath(validating: "/secret-source")
        try await service.archive(path, into: path, named: "secret-name")

        #expect(service.extensionName == "test")
        #expect(destination.messages == ["[archive] Starting compression", "[archive] Finished compression"])

        let quietService = LoggedArchiveService(service: ArchiveStub(), logger: logger, verbose: false)
        #expect(throws: ArchiveError.notFoundCli("secret-name")) {
            try quietService.unarchive(path, named: "secret-name")
        }
        #expect(destination.messages.dropFirst(2) == ["[archive] Failed extraction"])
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

private final class ArchiveDestination: LoggerDestination, @unchecked Sendable {
    let id = UUID().uuidString
    let minimumLevel: LogLevel = .debug
    let rules: [any LogRule] = []
    private let lock = NSLock()
    private var recorded: [String] = []

    var messages: [String] {
        lock.withLock { recorded }
    }

    func log(_ entry: LogEntry) {
        guard entry.message.hasPrefix("[archive]") else { return }

        lock.withLock { recorded.append(entry.message) }
    }
}
