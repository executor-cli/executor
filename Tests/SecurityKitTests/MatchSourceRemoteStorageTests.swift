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
        let directory = try AbsolutePath(validating: "/tmp/match-test")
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
            storage.getIntoAsyncReceivedInvocations.map(\.key) == ["match/certs/distribution/AppStore.cer"]
        )
        #expect(storage.getIntoAsyncReceivedInvocations.map(\.into) == ["/tmp/match-test"])
        #expect(encryption.decryptCallsCount == 1)
        #expect(encryption.decryptReceivedInvocations.first?.password == "secret")
        #expect(
            paths.map(\.pathString) == ["/tmp/match-test/match/certs/distribution/AppStore.cer"]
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
        let directory = try AbsolutePath(validating: "/tmp/match-test")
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
        #expect(storage.getIntoAsyncReceivedInvocations.map(\.key) == [
            "profiles/AppStore/com.example/foo.mobileprovision"
        ])
        #expect(encryption.decryptCallsCount == 1)
        #expect(
            paths.map(\.pathString) == [
                "/tmp/match-test/profiles/AppStore/com.example/foo.mobileprovision"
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
}
