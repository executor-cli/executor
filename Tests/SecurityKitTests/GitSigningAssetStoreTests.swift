#if os(macOS) || os(Linux)
import Foundation
import Path
import Testing
@testable import SecurityKit

struct GitSigningAssetStoreTests {
    private let repository = "https://example.invalid/signing.git"
    private let p12 = "TEAM/certs/AppStore/distribution.p12"
    private let profile = "TEAM/profiles/AppStore/com.example.app/test.mobileprovision"

    @Test
    func gitLookupAndVersionProbe() throws {
        let stub = CLILookupStub()
        let directory = FileManager.default.temporaryDirectory
        #expect(throws: GitAssetError.unavailable) { try GitCLI(directory: directory, fileManager: stub) }
        #expect(stub.pathForCLINames == ["git"])
        stub.pathForCLIReturnValue = "/usr/bin/false"
        #expect(throws: GitAssetError.unavailable) { try GitCLI(directory: directory, fileManager: stub) }
        let git = try GitCLI(directory: directory)
        #expect(try git.run(["--version"]).starts(with: "git version ".utf8))
    }

    @Test
    func invalidInputsFailBeforeClone() throws {
        let git = try GitCLI(directory: FileManager.default.temporaryDirectory)
        func make(
            _ url: String,
            branch: String = "main",
            token: String = "dummy",
            team: String = "TEAM"
        ) throws -> GitSigningAssetStore {
            try GitSigningAssetStore(
                git: git,
                repository: url,
                branch: branch,
                teamID: team,
                accessToken: token
            )
        }
        for url in [
            "git@example.invalid:repo",
            "http://example.invalid/repo",
            "https://user@example.invalid/repo",
            repository + "?token=dummy"
        ] {
            #expect(throws: GitAssetError.repository) { try make(url) }
        }
        #expect(throws: GitAssetError.credentials) { try make(repository, token: "") }
        #expect(throws: GitAssetError.ref) { try make(repository, branch: "bad..ref") }
        #expect(throws: GitAssetError.team) { try make(repository, team: "../other") }
    }

    @Test
    func readsOnlyRequestedBranchAndTeam() async throws {
        let manager = FileManager.default
        let root = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try manager.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? manager.removeItem(at: root) }
        let git = try GitCLI(directory: root)
        _ = try git.run(["init", "--template=", "origin"])
        _ = try git.run(["-C", "origin", "checkout", "-b", "release/signing"])
        let bytes = Data([0, 255, 1])
        for path in [
            p12,
            profile,
            "OTHER/certs/AppStore/distribution.p12",
            "TEAM/certs/AppStore/com.example.app/wrong.mobileprovision"
        ] {
            let item = root.appendingPathComponent("origin/" + path)
            try manager.createDirectory(
                at: item.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try bytes.write(to: item)
        }
        _ = try git.run(["-C", "origin", "add", "."])
        _ = try git.run([
            "-C",
            "origin",
            "-c",
            "user.name=Test",
            "-c",
            "user.email=test@example.invalid",
            "commit",
            "-m",
            "fixture"
        ])
        _ = try git.run(["-C", "origin", "checkout", "-b", "other"])

        // Redirect only the synthetic HTTPS URL to the local fixture inside this test executable.
        let wrapper = root.appendingPathComponent("git-wrapper")
        let script = """
        #!/bin/sh
        set -eu
        case "$*" in
          --version) echo 'any version'; touch probed; exit 0 ;;
          *dummy*) exit 1 ;;
          *clone*)
            test -f probed
            test "$("$GIT_ASKPASS" 'Password for fixture')" = dummy
            export GIT_ALLOW_PROTOCOL=file
            exec "\(git.executable.path)" -c "url.file://$PWD/origin.insteadOf=\(repository)" "$@" ;;
          *) test -z "${MATCH_GIT_ACCESS_TOKEN:-}" ;;
        esac
        exec "\(git.executable.path)" "$@"
        """
        try Data(script.utf8).write(to: wrapper)
        try manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: wrapper.path)
        let lookup = CLILookupStub()
        lookup.pathForCLIReturnValue = wrapper.path
        let store = try GitSigningAssetStore(
            git: GitCLI(directory: root, fileManager: lookup), repository: repository,
            branch: "release/signing", teamID: "TEAM", accessToken: "dummy"
        )
        #expect(try await store.keys() == [p12, profile])
        #expect(try await store.read(p12) == bytes)
        #expect(try !String(contentsOf: root.appendingPathComponent("askpass"), encoding: .utf8)
            .contains("dummy"))
        let encryption = EncryptionServiceMock()
        let source = MatchSourceRemoteStorage(
            storage: store, encryptionService: encryption,
            matchRegex: MatchRegexFactory.make(regexType: .optimized),
            password: "secret", logger: NoopLoggerWrapper(), verbose: false, teamID: "TEAM"
        )
        let request = MatchAssetRequest(
            appName: "com.example.app", type: .appstore, platforms: [.iOS],
            certificateFormats: [.cer, .p12], profileFormats: [.mobileProvision]
        )
        let directory = AbsolutePath.temporary.appending(component: UUID().uuidString)
        defer { try? manager.removeItem(at: directory.path) }
        let files = try await source.fetchSigningAssets(request, into: directory)
        #expect(files.certificates.count == 1)
        #expect(files.profiles.count == 1)
        #expect(encryption.decryptCallsCount == 2)
    }
}
#endif
