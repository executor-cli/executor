import Foundation
import Testing

/// Local `security` commands (encryption, keychains) and the clean failure of the S3-backed ones.
@Suite(.enabled(if: Integration.isEnabled), .serialized)
struct SecurityCommandsTests {
    @Test
    func encryptThenDecryptRestoresTheFile() throws {
        let fixture = try Fixture("SPM/Calculator")
        try "signing secret\n".write(to: fixture.url("secret.txt"), atomically: true, encoding: .utf8)

        let encrypt = try fixture.executor(["security", "encrypt", "secret.txt", "--password", "fixture"])
        #expect(encrypt.status == 0, "\(encrypt.output)")
        #expect(!fixture.contents("secret.txt").contains("signing secret"))

        let wrongPassword = try fixture.executor(["security", "decrypt", "secret.txt", "--password", "wrong"])
        #expect(wrongPassword.status != 0, "\(wrongPassword.output)")

        let decrypt = try fixture.executor(["security", "decrypt", "secret.txt", "--password", "fixture"])
        #expect(decrypt.status == 0, "\(decrypt.output)")
        #expect(fixture.contents("secret.txt") == "signing secret\n")
    }

    @Test
    func matchWithoutCredentialsFailsWithAClearError() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(
            [
                "security",
                "match",
                "install",
                "remote-storage",
                "com.executor.fixtures.app",
                "--endpoint",
                "http://localhost",
                "--client-timeout",
                "1"
            ],
            environment: Integration.noAWSEnvironment
        )
        #expect(result.status != 0)
        #expect(result.output.contains("AWS Access Key ID"), "\(result.output)")
    }

#if os(macOS)
    /// Creates a throwaway keychain and checks the user's keychain search list is left as it was.
    @Test
    func keychainLifecycle() throws {
        let fixture = try Fixture("SPM/Calculator")
        let name = "executor-integration-\(UUID().uuidString.prefix(8))"
        let searchListBefore = try userKeychainSearchList(fixture)
        defer { _ = try? fixture.executor(["security", "keychain", "delete", name]) }

        let create = try fixture.executor(["security", "keychain", "create", name, "--password", "fixture"])
        #expect(create.status == 0, "\(create.output)")

        let listCerts = try fixture.executor(["security", "keychain", "list-certs", name])
        #expect(listCerts.status == 0, "\(listCerts.output)")
        #expect(listCerts.output.contains("0 identities"), "\(listCerts.output)")

        #expect(try fixture.executor(["security", "keychain", "lock", name]).status == 0)
        let unlock = try fixture.executor(["security", "keychain", "unlock", name, "--password", "fixture"])
        #expect(unlock.status == 0, "\(unlock.output)")

        let find = try fixture.executor(["security", "keychain", "find", name, "--cert-name", "No Such Cert"])
        #expect(find.status != 0, "\(find.output)")

        let delete = try fixture.executor(["security", "keychain", "delete", name])
        #expect(delete.status == 0, "\(delete.output)")
        let keychainFile = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Keychains/\(name).keychain-db")
        #expect(!FileManager.default.fileExists(atPath: keychainFile.path))
        #expect(try userKeychainSearchList(fixture) == searchListBefore)
    }

    private func userKeychainSearchList(_ fixture: Fixture) throws -> String {
        try fixture.run(URL(fileURLWithPath: "/usr/bin/security"), ["list-keychains", "-d", "user"]).output
    }
#endif
}
