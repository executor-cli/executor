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

        var output: String {
            lock.withLock { messages.joined(separator: "\n") }
        }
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

    enum Validation: CaseIterable {
        case skipped
        case accepted
        case rejected
    }

    enum Tool: CaseIterable {
        case altool
        case launcher
        case standalone
    }

    @Test(arguments: Tool.allCases, Validation.allCases)
    func calculatorDelivery(tool: Tool, validation: Validation) async throws {
        let itms = tool != .altool
        let standalone = tool == .standalone ? "/tools/iTMSTransporter" : nil
        let prefix = tool == .launcher ? ["iTMSTransporter", "-m"] : ["-m"]
        let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
        try FileManager.default.createDirectory(at: root.path, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root.path) }
        try Data(json.utf8).write(to: root.appending(component: "fastlane.json").path)
        let file = root.appending(component: "CalculatorApp.ipa")
        if let ipa = ProcessInfo.processInfo.environment["EXECUTOR_CALCULATOR_IPA"] {
            try FileManager.default.copyItem(atPath: ipa, toPath: file.pathString)
        } else {
            try Data().write(to: file.path)
        }
        let token = AppleAPITokenOperationFactory.make(directory: root)
        let tools = Tools(failure: .none)
        let transporter: any AppTransporter = itms
            ? ITMSTransporter(executable: standalone)
            : ITuneTransporterFactory.make()
        let service = DeployKitFactory.makeDeploy(
            deployOperation: transporter,
            validator: validation == .skipped ? nil : ITuneTransporterFactory.make(),
            appleAPITokenOperation: token,
            archiveServices: tools, exportArchiveServices: tools, version: tools
        )
        let options = DeployServiceParameters(
            buildNumber: "4", tag: "1.0.0", scheme: "CalculatorApp", platform: .iOS,
            archivePath: root, exportArchivePath: root, exportOptionsPlist: nil,
            sentryProjectId: nil, enableClining: false
        )
        let runner = CommandLineRunnerStub { command in
            if command.arguments == ["-f", "altool"] {
                return .init(exitCode: 0, stdout: Data("/tools/altool".utf8))
            }
            if itms, command.executable != "/tools/altool" {
                let work = try #require(command.workingDirectory)
                let key = work.appendingPathComponent("private_keys/AuthKey_FIXTURE.p8")
                #expect(try Data(contentsOf: key) == Data("fixture".utf8))
                #expect(command.executable == (standalone ?? "/usr/bin/xcrun"))
                #expect(command.arguments.starts(with: prefix))
                #expect(command.arguments.dropFirst(prefix.count + 1).elementsEqual([
                    "-assetFile", file.pathString, "-apiKey", "FIXTURE", "-apiIssuer", "ID"
                ]))
            } else {
                #expect(command.arguments.contains(file.pathString))
            }
            return .init(exitCode: validation == .rejected ? 1 : 0)
        }
        try await CommandRunner.$current.withValue(runner) {
            if validation == .rejected {
                await #expect(throws: (any Error).self) { try await service.deploy(options: options) }
            } else {
                try await service.deploy(options: options)
            }
        }
        let commands = await runner.commands.filter { $0.arguments.first != "-f" }
        let actions = commands
            .compactMap { $0.arguments.dropFirst($0.arguments.starts(with: prefix) ? prefix.count : 0).first }
        let check = "--validate-app"
        let upload = itms ? "upload" : "--upload-app"
        switch validation {
        case .skipped: #expect(actions == [upload])
        case .accepted: #expect(actions == [check, upload])
        case .rejected: #expect(actions == [check])
        }
        for work in commands.compactMap(\.workingDirectory) {
            #expect(!FileManager.default.fileExists(atPath: work.path))
        }
        #expect(!FileManager.default.fileExists(atPath: token.directory.pathString))
    }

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
        let destination = RecordingDestination()
        let logger = try LoggerWrapperFactory.makeLoggerKit(for: "deploy-test", destinations: [destination])
        defer { AppLoggerDefault.shared.removeDestination(id: destination.id) }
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
        let failed = destination.output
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
        let success = destination.output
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
