import Foundation
import Path
import Testing
@testable import SecurityKit

struct MatchSourceRemoteStorageDryRunTests {
    @Test
    func given_mixed_bucket_when_dry_run_certificates_then_matched_unmatched_partitioned() async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = [
            "match/certs/distribution/AppStore.cer",
            "match/certs/development/Dev.cer",
            "match/profiles/AppStore/com.example/foo.mobileprovision"
        ]
        let regex = MatchRegexMock()
        regex.certsReturnValue = ".*/certs/distribution/.*\\.cer$"
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: EncryptionServiceMock(),
            matchRegex: regex,
            password: "secret",
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let report = try await sut.dryRunCertificates(
            appName: nil,
            type: .appstore,
            into: directory,
            platforms: [.iOS],
            formats: [.cer]
        )

        // THEN
        #expect(report.kind == .certificates)
        #expect(report.pattern == ".*/certs/distribution/.*\\.cer$")
        #expect(report.matched == ["match/certs/distribution/AppStore.cer"])
        #expect(Set(report.unmatched) == Set([
            "match/certs/development/Dev.cer",
            "match/profiles/AppStore/com.example/foo.mobileprovision"
        ]))
        #expect(report.localFiles.map(\.pathString) == [
            "\(directory.pathString)/match/certs/distribution/AppStore.cer"
        ])
    }

    @Test
    func given_mixed_bucket_when_dry_run_profiles_then_matched_unmatched_partitioned() async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = [
            "profiles/AppStore/com.example/foo.mobileprovision",
            "profiles/AppStore/com.other/bar.mobileprovision",
            "certs/distribution/AppStore.cer"
        ]
        let regex = MatchRegexMock()
        regex.profilesReturnValue = ".*/AppStore/com\\.example/.*\\.(mobileprovision|provisionprofile)$"
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: EncryptionServiceMock(),
            matchRegex: regex,
            password: "pw",
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let report = try await sut.dryRunProfiles(
            appName: "com.example",
            type: .appstore,
            into: directory,
            formats: [.mobileProvision]
        )

        // THEN
        #expect(report.kind == .profiles)
        #expect(report.pattern == ".*/AppStore/com\\.example/.*\\.(mobileprovision|provisionprofile)$")
        #expect(report.matched == ["profiles/AppStore/com.example/foo.mobileprovision"])
        #expect(Set(report.unmatched) == Set([
            "profiles/AppStore/com.other/bar.mobileprovision",
            "certs/distribution/AppStore.cer"
        ]))
        #expect(regex.profilesReceivedInvocations.first?.appName == "com.example")
    }

    @Test
    func given_no_matches_when_dry_run_certificates_then_returns_empty_matched_without_throwing(
    ) async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = [
            "unrelated/key1.txt",
            "unrelated/key2.txt"
        ]
        let regex = MatchRegexMock()
        regex.certsReturnValue = ".*/certs/distribution/.*\\.cer$"
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: EncryptionServiceMock(),
            matchRegex: regex,
            password: nil,
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let report = try await sut.dryRunCertificates(
            appName: nil,
            type: .appstore,
            into: directory,
            platforms: [.iOS],
            formats: [.cer]
        )

        // THEN
        #expect(report.matched.isEmpty)
        #expect(Set(report.unmatched) == Set(["unrelated/key1.txt", "unrelated/key2.txt"]))
        #expect(report.localFiles.isEmpty)
    }

    @Test
    func given_no_matches_when_dry_run_profiles_then_returns_empty_matched_without_throwing() async throws {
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

        // WHEN
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let report = try await sut.dryRunProfiles(
            appName: "com.missing",
            type: .appstore,
            into: directory,
            formats: [.mobileProvision]
        )

        // THEN
        #expect(report.matched.isEmpty)
        #expect(report.unmatched == ["unrelated/key.txt"])
        #expect(report.localFiles.isEmpty)
    }

    @Test
    func given_empty_bucket_when_dry_run_certificates_then_both_lists_empty() async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = []
        let regex = MatchRegexMock()
        regex.certsReturnValue = ".*"
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: EncryptionServiceMock(),
            matchRegex: regex,
            password: nil,
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let report = try await sut.dryRunCertificates(
            appName: nil,
            type: .appstore,
            into: directory,
            platforms: [.iOS],
            formats: [.cer]
        )

        // THEN
        #expect(report.matched.isEmpty)
        #expect(report.unmatched.isEmpty)
        #expect(report.localFiles.isEmpty)
        #expect(report.pattern == ".*")
    }

    @Test
    func given_dry_run_then_pattern_returned_verbatim_for_diagnostics() async throws {
        // GIVEN
        let storage = RemoteFilesStorageMock()
        storage.lsAsyncReturnValue = []
        let regex = MatchRegexMock()
        regex.certsReturnValue = "^certs/distribution/[A-Z]+\\.cer$"
        let sut = MatchSourceFactory.makeRemoteStorage(
            s3Storage: storage,
            encryptionService: EncryptionServiceMock(),
            matchRegex: regex,
            password: nil,
            logger: NoopLoggerWrapper(),
            verbose: false
        )

        // WHEN
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory.path) }
        let report = try await sut.dryRunCertificates(
            appName: nil,
            type: .development,
            into: directory,
            platforms: [.iOS],
            formats: [.cer]
        )

        // THEN
        #expect(report.pattern == "^certs/distribution/[A-Z]+\\.cer$")
    }
}
