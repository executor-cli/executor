import ExecutorCore
import Foundation
import SemanticVersionKit
import Testing
@testable import DestinationDevices

struct DestinationLoggingTests {
    @Test
    func verboseDeviceQueryDoesNotLogArgumentsOrOutput() async throws {
        let recorder = Recorder()
        let service = DevicesServiceDefault(verbose: true, log: recorder.log) { _ in
            Data(#"{"devices":{"private-runtime":[]}}"#.utf8)
        }
        let result = try await service.fetchDevices(arguments: ["private-device"], onlyAvailable: true)

        #expect(result.devices["private-runtime"] != nil)
        #expect(recorder.events == [
            "debug [destination] Querying simulator inventory",
            "debug [destination] Loaded simulator inventory"
        ])
    }

    @Test
    func failedCommandPreservesTheOriginalErrorWithoutLoggingItsContents() async throws {
        let recorder = Recorder()
        let service = DevicesServiceDefault(verbose: true, log: recorder.log) { _ in
            throw Failure.tool("private-stderr")
        }

        await #expect(throws: Failure.tool("private-stderr")) {
            try await service.getRunnerOsVersion()
        }
        #expect(recorder.events == [
            "debug [destination] Reading runner version",
            "error [destination] Failed to read runner version"
        ])
    }

    @Test
    func malformedOutputFailsWithoutLoggingTheResponse() async throws {
        let recorder = Recorder()
        let service = DevicesServiceDefault(verbose: true, log: recorder.log) { _ in
            Data("private-output".utf8)
        }

        await #expect(throws: (any Error).self) {
            try await service.fetchDeviceList(arguments: ["private-name"])
        }
        #expect(recorder.events == [
            "debug [destination] Querying simulator inventory",
            "error [destination] Failed to load simulator inventory"
        ])
    }

    @Test
    func validationReportsOutcomesWithoutLoggingVersions() throws {
        let recorder = Recorder()
        let validation = SemanticVersionFactory.makeValidationUseCase(log: recorder.log)

        #expect(try validation.isMajorVersionValid(currentVersion: "17.1", expectedVersion: "17.2"))
        #expect(try !validation.isMajorVersionValid(currentVersion: "17.1", expectedVersion: "18.0"))
        do {
            _ = try validation.isMajorVersionValid(currentVersion: "17.1", expectedVersion: "private-version")
            Issue.record("Expected an invalid version")
        } catch let SemanticVersionError.notValidVersion(value) {
            #expect(value == "private-version")
        }

        #expect(recorder.events == [
            "debug [semantic-version] Checking major versions",
            "debug [semantic-version] Major versions match",
            "debug [semantic-version] Checking major versions",
            "debug [semantic-version] Major versions differ",
            "debug [semantic-version] Checking major versions",
            "error [semantic-version] Invalid expected version"
        ])
    }

    private enum Failure: Error, Equatable {
        case tool(String)
    }

    private final class Recorder: @unchecked Sendable {
        private let lock = NSLock()
        private var messages: [String] = []

        var events: [String] {
            lock.withLock { messages }
        }

        var log: ServiceLog {
            ServiceLog { [self] level, message in
                lock.withLock { messages.append("\(level) \(message)") }
            }
        }
    }
}
