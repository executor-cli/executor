import ExecutorCore
import Foundation
import Testing
@testable import SecurityKit

struct MatchInstallValidationTests {
    enum Scenario: CaseIterable {
        case success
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
        keychain.existsReturnValue = false
        keychain.keychainPathReturnValue = root.appending(component: "fixture.keychain-db")
        keychain.listCertificatesReturnValue = IdentityListing(valid: [identity])
        keychain.signingIdentities = scenario == .basicOnly ? .empty : IdentityListing(valid: [identity])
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
        case .success:
            try await run()
            #expect(keychain.setKeyPartitionListForAppleToolsCallsCount == 1)
            #expect(source.fetchProfilesCallsCount == 1)
        case .basicOnly, .unexpectedIdentity:
            await #expect(throws: SecurityError.noValidSigningIdentity) { try await run() }
            #expect(keychain.importP12CallsCount == 1)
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

        #expect(source.fetchCertificatesCallsCount == 1)
        let staging = try #require(source.fetchCertificatesReceivedArguments?.directory)
        #expect(!FileManager.default.fileExists(atPath: staging.pathString))
        #expect(try Data(contentsOf: installed.path) ==
            Data((scenario == .success ? "new" : "original").utf8))
    }
}
