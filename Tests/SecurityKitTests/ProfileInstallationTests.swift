import ExecutorCore
import Foundation
import Testing
@testable import SecurityKit

struct ProfileInstallationTests {
    private let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
    private var directory: AbsolutePath {
        root.appending(component: "installed")
    }

    private func profile(
        _ value: UInt8, uuid: String = UUID().uuidString, ext: String = "mobileprovision"
    ) throws -> ProvisioningProfile {
        let folder = root.appending(component: String(value))
        try FileManager.default.createDirectory(at: folder.path, withIntermediateDirectories: true)
        let path = folder.appending(component: "same-name." + ext)
        try Data([value]).write(to: path.path)
        return ProvisioningProfile(
            path: path, uuid: uuid, name: "test", teamIdentifier: "TEAM",
            applicationIdentifier: "TEAM.com.example", expirationDate: .distantFuture,
            allowsAppStoreDistribution: true
        )
    }

    private func destination(_ profile: ProvisioningProfile) -> URL {
        directory.path
            .appendingPathComponent(profile.uuid.uppercased() + "." + (profile.path.extension ?? ""))
    }

    @Test
    func standaloneInstallsByUUIDAndRestoresOnlyChangedProfiles() async throws {
        defer { try? FileManager.default.removeItem(at: root.path) }
        let created = try profile(1, uuid: UUID().uuidString.lowercased())
        let replaced = try profile(2)
        let reused = try profile(3, ext: "provisionprofile")
        try FileManager.default.createDirectory(at: directory.path, withIntermediateDirectories: true)
        try Data([0]).write(to: destination(replaced))
        try Data([3]).write(to: destination(reused))
        let unrelated = directory.path.appendingPathComponent(created.path.basename)
        try Data([4]).write(to: unrelated)
        let source = MatchSourceMock()
        let decoder = ProvisioningProfileServiceMock()
        decoder.listReturnValue = [created, replaced, reused]
        source.fetchProfilesReturnValue = decoder.listReturnValue.map(\.path)
        let service = MatchServicesFactory.make(
            keychainService: KeychainServicesMock(), matchSource: source, logger: NoopLoggerWrapper(),
            openSSL: OpenSSLServiceMock(), profilesDirectory: directory, profileService: decoder
        )
        let report = try await service.installProfiles(
            "com.example", type: .appstore, directory: root, formats: [.mobileProvision, .provisionProfile]
        )
        #expect(report.installed.map(\.basename) == [created, replaced]
            .map { destination($0).lastPathComponent })
        #expect(report.replaced.map(\.basename) == [destination(replaced).lastPathComponent])
        #expect(report.reused.map(\.basename) == [destination(reused).lastPathComponent])
        #expect(try Data(contentsOf: destination(created)) == Data([1]))
        #expect(try Data(contentsOf: destination(replaced)) == Data([2]))
        let journal = try #require(report.journal)
        #expect(FileManager.default.fileExists(atPath: journal.pathString))
        let repeated = try service.installProfiles(batch: ProfileInstallation(decoder.listReturnValue))
        #expect(repeated.reused.count == 3)
        #expect(repeated.journal == nil)
        try service.restoreProfiles(installationID: #require(report.installationID))
        #expect(!FileManager.default.fileExists(atPath: journal.pathString))
        #expect(!FileManager.default.fileExists(atPath: destination(created).path))
        #expect(try Data(contentsOf: destination(replaced)) == Data([0]))
        #expect(try Data(contentsOf: destination(reused)) == Data([3]))
        #expect(try Data(contentsOf: unrelated) == Data([4]))
    }

    @Test
    func midBatchFailureRestoresReplacedAndRemovesCreated() throws {
        defer { try? FileManager.default.removeItem(at: root.path) }
        let replaced = try profile(1)
        let created = try profile(2)
        let last = try profile(3)
        try FileManager.default.createDirectory(at: directory.path, withIntermediateDirectories: true)
        try Data([0]).write(to: destination(replaced))
        var store = ProfileStore(directory: directory, fileManager: FileManager.default)
        store.publish = { source, target in
            if target.lastPathComponent == destination(last).lastPathComponent {
                try Data([9]).write(to: target)
            }
            try FileManager.default.linkItem(at: source, to: target)
        }
        let batch = try ProfileInstallation([replaced, created, last])
        #expect(throws: (any Error).self) { try store.install(batch) }
        #expect(try Data(contentsOf: destination(replaced)) == Data([0]))
        #expect(!FileManager.default.fileExists(atPath: destination(created).path))
        #expect(try Data(contentsOf: destination(last)) == Data([9]))
    }

    @Test
    func refusesSymlinkDestinations() throws {
        defer { try? FileManager.default.removeItem(at: root.path) }
        let item = try profile(1)
        let other = try profile(2)
        try FileManager.default.createDirectory(at: directory.path, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: destination(item), withDestinationURL: other.path.path)
        let store = ProfileStore(directory: directory, fileManager: FileManager.default)
        let batch = try ProfileInstallation([item])
        #expect(throws: SecurityError.self) { try store.install(batch) }
        #expect(try Data(contentsOf: other.path.path) == Data([2]))
        #expect(try Data(contentsOf: destination(item)) == Data([2]))
    }

    @Test
    func refusesConflictsAndPreservesLaterEdits() throws {
        defer { try? FileManager.default.removeItem(at: root.path) }
        let first = try profile(1)
        let conflict = try profile(2, uuid: first.uuid.lowercased())
        let unsupported = try profile(3, ext: "txt")
        #expect(throws: SecurityError.self) { try ProfileInstallation([first, conflict]) }
        #expect(throws: SecurityError.self) { try ProfileInstallation([unsupported]) }
        let batch = try ProfileInstallation([first, first])
        try Data([5]).write(to: first.path.path)
        let store = ProfileStore(directory: directory, fileManager: FileManager.default)
        let report = try store.install(batch)
        #expect(report.installed.count == 1)
        #expect(try Data(contentsOf: destination(first)) == Data([1]))
        try Data([9]).write(to: destination(first))
        let id = try #require(report.installationID)
        #expect(throws: SecurityError.self) { try store.restore(id) }
        #expect(try Data(contentsOf: destination(first)) == Data([9]))
        let journal = try #require(report.journal)
        #expect(FileManager.default.fileExists(atPath: journal.pathString))
    }

    @Test(arguments: [true, false])
    func deletionAndProfileRecoveryAreIndependent(_ deletionFails: Bool) async throws {
        defer { try? FileManager.default.removeItem(at: root.path) }
        let created = try profile(1)
        let edited = try profile(2)
        let target = root.appending(component: "build.keychain-db")
        try Data().write(to: target.path)
        let store = ProfileStore(directory: directory, fileManager: FileManager.default)
        let report = try store.install(ProfileInstallation([created, edited]))
        let session = ProfileSession(keychain: target)
        try session.record(#require(report.installationID))
        let security = SecurityCommandMock()
        security.runSecurityReturnStringUsingClosure = { args in
            if args.first == "delete-keychain" {
                if deletionFails {
                    throw SecurityError.emptyFile
                }
                try FileManager.default.removeItem(at: target.path)
                return ""
            }
            return "/tmp/custom.keychain-db"
        }
        let service = KeychainServicesDefault(
            logger: NoopLoggerWrapper(), verbose: false, securityCommand: security,
            keychainsDirectory: root, profilesDirectory: directory
        )
        if !deletionFails {
            try Data([9]).write(to: destination(edited))
        }
        await #expect(throws: SecurityError.self) { try await service.deleteKeychain(name: "build") }
        #expect(!FileManager.default.fileExists(atPath: destination(created).path))
        #expect(FileManager.default.fileExists(atPath: target.pathString) == deletionFails)
        #expect(session.exists == !deletionFails)
        if !deletionFails {
            #expect(try Data(contentsOf: destination(edited)) == Data([9]))
            try Data([2]).write(to: destination(edited))
            try await service.deleteKeychain(name: "build")
            #expect(!session.exists)
        }
        #expect(!FileManager.default.fileExists(atPath: destination(edited).path))
    }
}
