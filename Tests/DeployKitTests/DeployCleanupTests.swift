import CommandLineKit
import CommandLineKitTesting
import DestinationDevices
import ExecutorCore
import Foundation
import LoggerKit
import LoggingKitWrapper
import Testing
import XcodeBuild
@testable import DeployKit

struct DeployCleanupTests {
    /// Capture messages before deploy returns. The file destination queues writes asynchronously.
    private final class RecordingDestination: LoggerDestination, @unchecked Sendable {
        let id = UUID().uuidString
        let minimumLevel: LogLevel = .debug
        let rules: [any LogRule] = []
        private let lock = NSLock()
        private var messages: [String] = []

        func log(_ entry: LogEntry) {
            lock.withLock { messages.append(entry.message) }
        }

        func output(for component: String) -> String {
            lock.withLock { messages.filter { $0.hasPrefix("[\(component)]") }.joined(separator: "\n") }
        }
    }

    // SwiftLog permits a single process-wide bootstrap. Separate concurrent tests by component.
    private static let destination = RecordingDestination()
    private static let logger = Result {
        try LoggerWrapperFactory.makeLoggerKit(for: "deploy-test", destinations: [destination])
    }

    enum Failure: Error, CaseIterable {
        case version
        case archive
        case export
        case upload
        case none
    }

    private struct Tools: AgvToolOperation, XcodeBuildServices, ITuneTransporter {
        let failure: Failure

        func setNewVersion(_ newVersion: String) async throws {
            if failure == .version {
                throw failure
            }
        }

        func setNewMarketingVersion(_ newMarketingVersion: String) async throws {}

        func build(
            forType type: XcodeBuildType,
            parameters: XcodeBuildParameters,
            verbose: Bool
        ) async throws {
            if type == .archive, failure == .archive {
                throw failure
            }
            if type == .exportArchive, failure == .export {
                throw failure
            }
        }

        func altoolValidateApp(
            file: AbsolutePath, platform: Platform, auth: XcodeAuth, buildNumber: String,
            marketingVersion: String
        ) async throws {
            #expect(try Data(contentsOf: auth.authKeyP8File.path) == Data("fixture".utf8))
        }

        func altoolUploadApp(file: AbsolutePath, platform: Platform, auth: XcodeAuth) async throws {
            if failure == .upload {
                throw failure
            }
        }

        func uploadHostedContent(
            file: AbsolutePath, platform: Platform, auth: XcodeAuth, bundleID: String,
            appleID: String, ascPublicID: String, buildNumber: String, tag: String, sku: String
        ) async throws {
            throw Failure.none
        }

        func listApplications(auth: XcodeAuth) async throws -> ListAppModel {
            throw Failure.none
        }

        func altoolListProviders(auth: XcodeAuth) async throws -> ListProvider {
            throw Failure.none
        }
    }

    private let json = #"{"key_id":"FIXTURE","issuer_id":"ID","key":"fixture","duration":1200,"in_house":false}"#

    @Test(arguments: Failure.allCases)
    func preservesInputsAndRemovesSessionFiles(_ failure: Failure) async throws {
        let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
        try FileManager.default.createDirectory(at: root.path, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root.path) }
        let input = root.appending(component: "fastlane.json")
        let existing = root.appending(component: "AuthKey_FIXTURE.p8")
        try Data(json.utf8).write(to: input.path)
        try Data([1]).write(to: existing.path)
        try Data().write(to: root.appending(component: "App.ipa").path)
        let token = AppleAPITokenOperationFactory.make(directory: root)
        let tools = Tools(failure: failure)
        let service = DeployKitFactory.makeDeploy(
            deployOperation: tools, appleAPITokenOperation: token, archiveServices: tools,
            exportArchiveServices: tools, version: tools
        )
        let options = DeployServiceParameters(
            buildNumber: "1", tag: "1.0", scheme: "App", platform: .iOS,
            archivePath: root, exportArchivePath: root, exportOptionsPlist: nil,
            sentryProjectId: nil, enableClining: false
        )
        if failure == .none {
            try await service.deploy(options: options)
        } else {
            await #expect(throws: failure) { try await service.deploy(options: options) }
        }
        #expect(!FileManager.default.fileExists(atPath: token.directory.pathString))
        #expect(try Data(contentsOf: input.path) == Data(json.utf8))
        #expect(try Data(contentsOf: existing.path) == Data([1]))
    }

    @Test
    func validationFailureReportsBothStreamsBeforeCleanupAndSkipsUpload() async throws {
        let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
        try FileManager.default.createDirectory(at: root.path, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root.path) }
        try Data(json.utf8).write(to: root.appending(component: "fastlane.json").path)
        try Data().write(to: root.appending(component: "Example.ipa").path)
        let token = AppleAPITokenOperationFactory.make(directory: root)
        let logger = try Self.logger.get()
        let tools = Tools(failure: .none)
        let service = DeployKitFactory.makeDeploy(
            deployOperation: ITuneTransporterFactory.make(), appleAPITokenOperation: token,
            archiveServices: tools, exportArchiveServices: tools, version: tools, logger: logger
        )
        let options = DeployServiceParameters(
            buildNumber: "1062", tag: "1.14.0", scheme: "Example", platform: .iOS,
            archivePath: root, exportArchivePath: root, exportOptionsPlist: nil,
            sentryProjectId: nil, enableClining: false
        )
        let runner = CommandLineRunnerStub(results: [
            .init(exitCode: 0, stdout: Data("/tools/altool\n".utf8)),
            .init(
                exitCode: 65,
                stdout: Data("Failed to validate package. FIXTURE".utf8),
                stderr: Data("ERROR ITMS-90000: Example rejection, key=fixture".utf8)
            )
        ])
        await CommandRunner.$current.withValue(runner) {
            await #expect(throws: AltoolFailure.self) { try await service.deploy(options: options) }
        }
        let commands = await runner.commands
        try #require(commands.count == 2)
        #expect(commands[1].arguments.first == "--validate-app")
        let log = Self.destination.output(for: "deploy")
        #expect(log.contains("Failed App Store validation"))
        #expect(log.contains("altool exit 65"))
        #expect(log.contains("stderr: ERROR ITMS-90000: Example rejection"))
        #expect(log.contains("stdout: Failed to validate package."))
        #expect(!log.contains("FIXTURE"))
        #expect(!log.contains("key=fixture"))
        let failure = try #require(log.range(of: "altool exit 65"))
        #expect(log[failure.upperBound...].contains("Finished temporary Apple credential cleanup"))
        #expect(!FileManager.default.fileExists(atPath: token.directory.pathString))
    }

    @Test
    func cleanupDoesNotRereadJSON() throws {
        let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
        try FileManager.default.createDirectory(at: root.path, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root.path) }
        let input = root.appending(component: "fastlane.json")
        try Data(json.utf8).write(to: input.path)
        let token = AppleAPITokenOperationFactory.make(directory: root)
        try token.loadFastlaneAPIToken()
        let key = token.directory.appending(component: "AuthKey_FIXTURE.p8")
        let attributes = try FileManager.default.attributesOfItem(atPath: key.pathString)
        #expect(attributes[.posixPermissions] as? Int == 0o600)
        try FileManager.default.removeItem(at: input.path)
        try token.unloadFastlaneAPIToken()
        try token.unloadFastlaneAPIToken()
        #expect(!FileManager.default.fileExists(atPath: token.directory.pathString))
    }

    @Test
    func failedKeyWriteStopsDeployment() {
        let manager = FileManagerInMemoryStub()
        manager.failCreation = true
        let token = AppleAPITokenOperationFactory.make(
            fileManager: manager, environment: { ["FASTLANE_API_TOKEN_JSON": json] }
        )
        #expect(throws: AppleAPITokenError.keyCreationFailed) { try token.loadFastlaneAPIToken() }
    }

    @Test
    func deploymentLogIncludesFailureAndCleanupWithoutCredentials() async throws {
        let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
        try FileManager.default.createDirectory(at: root.path, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root.path) }
        let logger = try Self.logger.get()
        let tools = Tools(failure: .none)
        let token = AppleAPITokenOperationMock(directory: root)
        token.loadFastlaneAPITokenReturnValue = FastlaneAPITokenJSONModel(
            keyID: "PRIVATEID", issuerID: "issuer", key: "private-fixture-key", duration: 1_200,
            inHouse: false
        )
        let tool = NotaryToolOperationMock()
        let stapler = StaplerOperationMock()
        let archives = ArchiveServiceMock()
        let service = DeployKitFactory.makeNotarize(
            deployOperation: tool, staplerOperation: stapler, zipArchiveService: archives,
            appleAPITokenOperation: token, archiveServices: tools, exportArchiveServices: tools,
            version: tools, logger: logger
        )
        let options = DeployServiceParameters(
            buildNumber: "123", tag: "1.0", scheme: "App", platform: .macOS,
            archivePath: root, exportArchivePath: root, exportOptionsPlist: nil,
            sentryProjectId: nil, enableClining: false
        )
        let app = root.appending(component: "App.app")
        try FileManager.default.createDirectory(at: app.path, withIntermediateDirectories: false)
        for status in ["Invalid", "In Progress", "Rejected"] {
            let message = "submission failed private-fixture-key"
            tool.submitExportFileXcodeAuthForceReturnValue = .init(
                id: "submission",
                status: status,
                message: message
            )
            token.unloadFastlaneAPITokenThrowableError = Failure.upload
            await #expect(throws: DeployServiceError.invalidNotarization(
                id: "submission", message: message, status: status
            )) {
                try await service.deploy(options: options)
            }
            #expect(!stapler.stapleExportFileVerboseCalled)
        }
        let failed = Self.destination.output(for: "notarize-xcode")
        #expect(failed.contains("[notarize-xcode] Starting xcodebuild archive"))
        #expect(failed.contains("Finished xcodebuild export"))
        #expect(failed.contains("Failed notarytool submit"))
        #expect(failed.contains("submission failed ***"))
        #expect(failed.contains("Failed temporary Apple credential cleanup"))
        #expect(!failed.contains("private-fixture-key"))
        #expect(!failed.contains("Completed App"))

        token.unloadFastlaneAPITokenThrowableError = nil
        tool.submitExportFileXcodeAuthForceReturnValue = .init(
            id: "submission",
            status: "Accepted",
            message: "OK"
        )
        try await service.deploy(options: options)
        #expect(stapler.stapleExportFileVerboseCallsCount == 1)
        #expect(archives.archiveReceivedInvocations.last?.named == "App-1.0-(123).zip")
        #expect(tool.submitExportFileXcodeAuthForceReceivedInvocations.last?.filePath.basename == "App.zip")
        let success = Self.destination.output(for: "notarize-xcode")
        #expect(success.contains("Notarization submission returned Accepted"))
        #expect(success.contains("Finished stapling"))
        #expect(success.contains("Completed App 1.0 (123)"))
    }

    @Test
    func sentryIsDisabledWithoutAProject() throws {
        for project in [nil, "", "  "] as [String?] {
            let operation = try SentryOperationFactory.make(
                projectID: project,
                authToken: nil,
                organizationID: nil
            )
            #expect(operation == nil)
        }
    }
}
