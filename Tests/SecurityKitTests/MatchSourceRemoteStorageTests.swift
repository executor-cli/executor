import Foundation
import Path
import Testing
@testable import SecurityKit

struct MatchSourceRemoteStorageTests {
    @Test
    func given_matching_cert_files_when_fetch_certificates_then_returns_local_paths() async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = [
            "match/certs/distribution/AppStore.cer",
            "match/certs/development/Dev.cer",
            "match/profiles/AppStore/com.example/foo.mobileprovision"
        ]
        let encryption = EncryptionServiceMock()
        let regex = MatchRegexMock()
        regex.certsReturnValue = ".*/certs/distribution/.*\\.cer$"
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: encryption,
            matchRegex: regex,
            password: "secret",
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let paths = try await sut.fetchCertificates(
            appName: nil,
            type: .appstore,
            into: directory,
            platforms: [.iOS],
            formats: [.cer]
        )

        // THEN
        #expect(storage.lsAsyncCallsCount == 1)
        #expect(
            storage.getAsyncKeys == ["match/certs/distribution/AppStore.cer"]
        )
        #expect(encryption.decryptCallsCount == 1)
        #expect(encryption.decryptReceivedInvocations.first?.password == "secret")
        #expect(
            paths.map(\.pathString) == ["\(directory.pathString)/match/certs/distribution/AppStore.cer"]
        )
    }

    @Test
    func given_matching_profile_files_when_fetch_profiles_then_returns_local_paths() async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = [
            "profiles/AppStore/com.example/foo.mobileprovision",
            "profiles/AppStore/com.other/bar.mobileprovision"
        ]
        let encryption = EncryptionServiceMock()
        let regex = MatchRegexMock()
        regex.profilesReturnValue = ".*/AppStore/com\\.example/.*\\.(mobileprovision|provisionprofile)$"
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: encryption,
            matchRegex: regex,
            password: "pw",
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let paths = try await sut.fetchProfiles(
            appName: "com.example",
            type: .appstore,
            into: directory,
            formats: [.mobileProvision]
        )

        // THEN
        #expect(storage.lsAsyncCallsCount == 1)
        #expect(storage.getAsyncKeys == [
            "profiles/AppStore/com.example/foo.mobileprovision"
        ])
        #expect(encryption.decryptCallsCount == 1)
        #expect(
            paths.map(\.pathString) == [
                "\(directory.pathString)/profiles/AppStore/com.example/foo.mobileprovision"
            ]
        )
        #expect(regex.profilesReceivedInvocations.first?.appName == "com.example")
    }

    @Test
    func given_no_matching_profile_files_when_fetch_profiles_then_throws_emptyFile() async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = ["unrelated/key.txt"]
        let regex = MatchRegexMock()
        regex.profilesReturnValue = ".*/AppStore/com\\.missing/.*\\.mobileprovision$"
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: EncryptionServiceMock(),
            matchRegex: regex,
            password: nil,
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN / THEN
        await #expect(throws: SecurityError.emptyFile) {
            _ = try await sut.fetchProfiles(
                appName: "com.missing",
                type: .appstore,
                into: AbsolutePath(validating: "/tmp/match-test"),
                formats: [.mobileProvision]
            )
        }
    }

    private let p12 = "TEAM/certs/AppStore/distribution.p12"
    private let profile = "TEAM/AppStore/com.example.app/abc.mobileprovision"
    private let request = MatchAssetRequest(
        appName: "com.example.app",
        type: .appstore,
        platforms: [.iOS],
        certificateFormats: [.cer, .p12],
        profileFormats: [.mobileProvision]
    )

    private func makeSource(
        _ storage: RemoteFilesStorageMock,
        encryption: EncryptionServiceMock = EncryptionServiceMock()
    ) -> any MatchSource {
        MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: encryption,
            matchRegex: MatchRegexFactory.make(regexType: .optimized),
            password: "fixture",
            logger: NoopLoggerWrapper(),
            teamID: "TEAM"
        )
    }

    @Test
    func completeBatchUsesOneListingAndOnlyExactSelectedKeys() async throws {
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = [
            profile, p12, p12 + ".backup", "OTHER/certs/AppStore/distribution.p12",
            "OTHER/AppStore/com.example.app/abc.mobileprovision",
            "TEAM/AppStore/comXexampleXapp/abc.mobileprovision"
        ]
        let encryption = EncryptionServiceMock()
        let source = makeSource(storage, encryption: encryption)
        let batch = try await source.fetchSigningAssets(request, into: directory)

        #expect(storage.lsAsyncCallsCount == 1)
        #expect(storage.getAsyncKeys == [p12, profile])
        #expect(storage.getIntoAsyncCallsCount == 0)
        #expect(batch.certificates.map(\.basename) == ["distribution.p12"])
        #expect(batch.profiles.map(\.basename) == ["abc.mobileprovision"])
        #expect(encryption.decryptReceivedInvocations.map(\.path) == batch.certificates + batch.profiles)
        #expect(try Data(contentsOf: batch.certificates[0].path) == Data(p12.utf8))
    }

    @Test
    func incompleteBatchFailsBeforeDownloading() async throws {
        let cases: [([String], SecurityError)] = [
            ([], .notFoundCert),
            ([profile], .notFoundCert),
            ([p12], .missingProvisioningProfiles),
            (["TEAM/certs/AppStore/distribution.cer", profile], .missingSigningP12)
        ]
        for (keys, error) in cases {
            let storage = RemoteFilesStorageMock()
            storage.lsAsyncReturnValue = keys
            let source = makeSource(storage)
            await #expect(throws: error) {
                try await source.fetchSigningAssets(request, into: .temporary)
            }
            #expect(storage.lsAsyncCallsCount == 1)
            #expect(storage.getAsyncKeys.isEmpty)
        }
    }

    @Test
    func emptyStandaloneCertificateSelectionFailsButAuditAllowsEmptySelections() async throws {
        let storage = RemoteFilesStorageMock()
        let source = makeSource(storage)
        await #expect(throws: SecurityError.notFoundCert) {
            try await source.fetchCertificates(
                appName: nil, type: .appstore, into: .temporary, platforms: [.iOS], formats: [.cer]
            )
        }
        let reports = try await source.dryRunSigningAssets(request, into: .temporary)
        #expect(reports.certificates.matched.isEmpty)
        #expect(reports.profiles.matched.isEmpty)
        #expect(storage.lsAsyncCallsCount == 2)
        #expect(storage.getAsyncKeys.isEmpty)
    }

    @Test
    func interruptedBatchDoesNotDecryptPartialDownloads() async throws {
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = [p12, profile]
        storage.getAsyncResult = { key in
            if key == profile {
                throw SecurityError.emptyFile
            }
            return Data(key.utf8)
        }
        let encryption = EncryptionServiceMock()
        let source = makeSource(storage, encryption: encryption)
        await #expect(throws: SecurityError.emptyFile) {
            try await source.fetchSigningAssets(request, into: directory)
        }
        #expect(encryption.decryptCallsCount == 0)
    }
}
