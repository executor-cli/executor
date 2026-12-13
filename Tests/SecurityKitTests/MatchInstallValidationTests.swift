import ExecutorCore
import Foundation
import Testing
@testable import SecurityKit

struct MatchInstallValidationTests {
    enum Scenario: CaseIterable {
        case success
        case headless
        case existing
        case customDefault
        case renamedLogin
        case failedDelete
        case failedCreate
        case failedRegistration
        case missingP12
        case wrongPassword
        case invalidCMS
        case invalidUUID
        case expired
        case wrongTeam
        case wrongBundle
        case mismatchedProfile
        case basicOnly
        case unexpectedIdentity
    }

    @Test(arguments: Scenario.allCases)
    func validatesBeforeMutating(_ scenario: Scenario) async throws {
        let root = AbsolutePath.temporary.appending(component: UUID().uuidString)
        let destination = root.appending(component: "installed")
        let path = root.appending(component: "fixture.mobileprovision")
        let uuid = UUID().uuidString
        let installed = destination.appending(component: uuid + ".mobileprovision")
        try FileManager.default.createDirectory(at: destination.path, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root.path) }
        try Data("new".utf8).write(to: path.path)
        try Data("original".utf8).write(to: installed.path)

        let source = MatchSourceMock()
        let keychain = KeychainServicesMock()
        let decoder = ProvisioningProfileServiceMock()
        let openssl = OpenSSLServiceMock()
        let cert = Data([1])
        let other = Data([2])
        let identity = Identity(index: 1, hash: "ABC", name: "Distribution")
        keychain.existsReturnValue = [.existing, .customDefault, .renamedLogin, .failedDelete]
            .contains(scenario)
        keychain.keychainPathReturnValue = root.appending(component: "fixture.keychain-db")
        let target = keychain.keychainPathReturnValue
        let names = scenario == .headless ? [] : ["custom keychain", "login"]
        let original = names.map { root.appending(component: $0 + ".keychain-db") }
        keychain.hasKeychainPreferences = scenario != .headless
        if keychain.hasKeychainPreferences {
            keychain.defaultKeychainReturnValue = scenario == .customDefault ? target : original[0]
            keychain.loginKeychainReturnValue = scenario == .renamedLogin ? target : original[1]
        }
        keychain.createKeychainReturnValue = target
        let initial = scenario == .existing ? [original[0], target, original[1]] : original
        keychain.listKeychainsForReturnValue = initial.map(\.pathString)
        if scenario == .failedDelete {
            keychain.deleteKeychainThrowableError = SecurityError.emptyFile
        }
        if scenario == .failedCreate {
            keychain.createKeychainThrowableError = SecurityError.emptyFile
        }
        keychain.setSearchListClosure = { [weak keychain] paths, _ in
            if paths.first == target {
                #expect(keychain?.importP12CallsCount == 1)
                #expect(try Data(contentsOf: installed.path) == Data("original".utf8))
                if scenario == .failedRegistration {
                    throw SecurityError.invalidKeychainSearchList
                }
                // The imported intermediate becomes available for trust evaluation on registration.
                if scenario != .basicOnly {
                    keychain?.signingIdentities = IdentityListing(valid: [identity])
                }
            }
            keychain?.listKeychainsForReturnValue = paths.map(\.pathString)
        }
        keychain.listCertificatesReturnValue = IdentityListing(valid: [identity])
        keychain.certificatesBySHA1ReturnValue = ["ABC": scenario == .unexpectedIdentity ? other : cert]
        source
            .fetchCertificatesReturnValue = scenario == .missingP12 ? [] :
            [root.appending(component: "a.p12")]
        source.fetchProfilesReturnValue = [path]
        openssl.signingCertificateResult = scenario == .wrongPassword
            ? .failure(.invalidSigningAsset("a.p12")) : .success(cert)
        let profile = ProvisioningProfile(
            path: path, uuid: scenario == .invalidUUID ? "../invalid" : uuid, name: "profile",
            teamIdentifier: scenario == .wrongTeam ? "OTHER" : "TEAM",
            applicationIdentifier: scenario == .wrongBundle ? "TEAM.other" : "TEAM.com.example.app",
            expirationDate: scenario == .expired ? .distantPast : .distantFuture,
            developerCertificates: scenario == .mismatchedProfile ? [other] : [cert, other],
            allowsAppStoreDistribution: true
        )
        decoder.listReturnValue = scenario == .invalidCMS ? [] : [profile]
        let logger = NoopLoggerWrapper()
        let service = MatchServicesFactory.make(
            keychainService: keychain, matchSource: source, logger: logger,
            openSSL: openssl, profilesDirectory: destination
        )
        let sut = MatchOrchestratorDefault(
            source: source, logger: logger, matchDryRunPrinter: .default, openSSLService: openssl,
            profileService: decoder, matchService: service, keychainService: keychain
        )
        func run() async throws {
            try await sut.runInstall(
                appName: "com.example.app", directory: root,
                shared: .init(teamID: "TEAM", type: .appstore),
                keychainArgs: .init(keychain: "fixture", keychainPassword: "pw", p12Password: "pw"),
                dryRun: false, verbose: false, platforms: [.iOS],
                certificateFormats: [.p12], profileFormats: [.mobileProvision]
            )
        }

        switch scenario {
        case .success, .headless, .existing:
            try await run()
            #expect(keychain.setKeyPartitionListForAppleToolsCallsCount == 1)
            #expect(source.fetchProfilesCallsCount == 1)
            #expect(keychain.setSearchListReceivedArguments?.keychains == [target] + original)
            #expect(keychain.createKeychainCallsCount == 1)
            #expect(keychain.deleteKeychainReceivedInvocations == (scenario == .existing ? ["fixture"] : []))
        case .customDefault, .renamedLogin, .failedCreate, .failedDelete:
            let expected: SecurityError = [.customDefault, .renamedLogin].contains(scenario)
                ? .cannotDeleteDefaultKeychain(name: "fixture") : .emptyFile
            await #expect(throws: expected) { try await run() }
            #expect(keychain.createKeychainCallsCount == (scenario == .failedCreate ? 1 : 0))
            #expect(keychain.deleteKeychainCallsCount == 0)
            #expect(keychain.setSearchListCallsCount == 0)
            #expect(keychain.importP12CallsCount == 0)
        case .failedRegistration:
            await #expect(throws: SecurityError.invalidKeychainSearchList) { try await run() }
            #expect(keychain.deleteKeychainReceivedInvocations == ["fixture"])
            #expect(keychain.listKeychainsForReturnValue == original.map(\.pathString))
        case .basicOnly, .unexpectedIdentity:
            await #expect(throws: SecurityError.noValidSigningIdentity) { try await run() }
            #expect(keychain.setSearchListReceivedArguments?.keychains == [target] + original)
            #expect(keychain.deleteKeychainReceivedInvocations == ["fixture"])
        default:
            await #expect(throws: (any Error).self) { try await run() }
            #expect(keychain.existsCallsCount == 0)
            #expect(keychain.createKeychainCallsCount == 0)
            #expect(keychain.deleteKeychainCallsCount == 0)
            #expect(keychain.unlockKeychainCallsCount == 0)
            #expect(keychain.setDefaultKeychainCallsCount == 0)
            #expect(keychain.addKeychainCallsCount == 0)
            #expect(keychain.importP12CallsCount == 0)
        }

        #expect(keychain.setDefaultKeychainCallsCount == 0)
        let session = ProfileSession(keychain: target)
        #expect(session.exists == [.success, .headless, .existing].contains(scenario))
        #expect(source.fetchCertificatesCallsCount == 1)
        let staging = try #require(source.fetchCertificatesReceivedArguments?.directory)
        #expect(!FileManager.default.fileExists(atPath: staging.pathString))
        #expect(try Data(contentsOf: installed.path) ==
            Data(([.success, .headless, .existing].contains(scenario) ? "new" : "original").utf8))
        if session.exists {
            let security = SecurityCommandMock()
            security.runSecurityReturnStringUsingReturnValue = original.first?.pathString ?? ""
            let cleanup = KeychainServicesDefault(
                logger: logger, verbose: false, securityCommand: security,
                keychainsDirectory: root, profilesDirectory: destination
            )
            try Data().write(to: target.path)
            try await cleanup.deleteKeychain(name: "fixture")
            #expect(security.runSecurityReturnStringUsingReceivedInvocations.last == [
                "delete-keychain", target.pathString
            ])
            #expect(try Data(contentsOf: installed.path) == Data("original".utf8))
            #expect(!session.exists)
        }
    }
}
