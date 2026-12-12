import ExecutorCore
import Foundation
import Testing
@testable import SecurityKit

struct BuildKeychainTests {
    @Test(arguments: ["", " ", "login", "LOGIN", "../login", "a/b", "a.keychain", "b.KEYCHAIN-DB"])
    func rejectsUnsafeName(_ name: String) {
        #expect(throws: SecurityError.invalidBuildKeychain) { try BuildKeychain.name(name) }
    }

    @Test(arguments: ["relative", "    \"/unterminated", "/tmp/bad\"", ""])
    func malformedSearchListFailsClosed(_ line: String) {
        #expect(throws: SecurityError.invalidKeychainSearchList) { try BuildKeychain.parse(line) }
    }

    @Test
    func rejectsAliasesToLoginEvenWithCustomDefault() throws {
        let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
        try FileManager.default.createDirectory(at: root.path, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root.path) }
        let login = root.appending(component: "login.keychain-db")
        let alias = root.appending(component: "build.keychain-db")
        try Data([1]).write(to: login.path)
        try FileManager.default.createSymbolicLink(at: alias.path, withDestinationURL: login.path)
        #expect(throws: SecurityError.invalidBuildKeychain) { try BuildKeychain.validateDestination(alias) }
        try FileManager.default.removeItem(at: alias.path)
        try FileManager.default.linkItem(at: login.path, to: alias.path)
        #expect(throws: SecurityError.invalidBuildKeychain) { try BuildKeychain.validateDestination(alias) }
        #expect(try Data(contentsOf: login.path) == Data([1]))
    }

    @Test(arguments: [true, false])
    func deployRestoresOriginalOrderOnSuccessAndFailure(_ fail: Bool) async throws {
        let service = KeychainServicesMock()
        let paths = ["custom default", "login", "build"].map {
            AbsolutePath.temporary.appending(component: $0 + ".keychain-db")
        }
        let target = paths[2]
        service.keychainPathReturnValue = target
        service.listKeychainsForReturnValue = paths.map(\.pathString)
        service.setSearchListClosure = { [weak service] list, _ in
            service?.listKeychainsForReturnValue = list.map(\.pathString)
        }
        service.signingIdentities = IdentityListing(valid: [Identity(index: 1, hash: "ABC", name: "fixture")])
        var ran = false
        do {
            try await service.withSigningKeychain(name: "build", password: "fixture") { path in
                #expect(service.keychainPathReceivedInvocations == ["build"])
                #expect(path == target)
                ran = true
                #expect(service.unlockKeychainCallsCount == 1)
                #expect(service.setSearchListReceivedArguments?.keychains == [target, paths[0], paths[1]])
                if fail {
                    throw SecurityError.emptyFile
                }
            }
            #expect(!fail)
        } catch SecurityError.emptyFile {
            #expect(fail)
        }
        #expect(ran)
        #expect(service.setSearchListReceivedArguments?.keychains == paths)
        #expect(service.setDefaultKeychainCallsCount == 0)
        #expect(service.deleteKeychainCallsCount == 0)
    }

    @Test
    func deployPreservesChangesMadeByAnotherProcess() async throws {
        let service = KeychainServicesMock()
        let target = AbsolutePath.temporary.appending(component: "build.keychain-db")
        service.keychainPathReturnValue = target
        service.listKeychainsForReturnValue = ["/tmp/login.keychain-db", "/tmp/old.keychain-db"]
        service.signingIdentities = IdentityListing(valid: [Identity(index: 1, hash: "ABC", name: "fixture")])
        service.setSearchListClosure = { [weak service] list, _ in
            service?.listKeychainsForReturnValue = list.map(\.pathString)
        }
        try await service.withSigningKeychain(name: "build", password: "fixture") { _ in
            service.listKeychainsForReturnValue = [
                target.pathString,
                "/tmp/new.keychain-db",
                "/tmp/login.keychain-db"
            ]
        }
        #expect(service.listKeychainsForReturnValue == ["/tmp/new.keychain-db", "/tmp/login.keychain-db"])
        #expect(service.deleteKeychainCallsCount == 0)
    }

    @Test
    func missingIdentityBlocksDeployment() async {
        let service = KeychainServicesMock()
        service.keychainPathReturnValue = AbsolutePath.temporary.appending(component: "build.keychain-db")
        await #expect(throws: SecurityError.noValidSigningIdentity) {
            try await service.withSigningKeychain(name: "build", password: "fixture") { _ in
                Issue.record("Deployment started without a signing identity")
            }
        }
        #expect(service.setSearchListCallsCount == 0)
    }
}
