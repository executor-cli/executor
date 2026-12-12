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

    @Test
    func dedicatedKeychainRequired() throws {
        let fixture = try Fixture("SPM/Calculator")
        let deploy = [
            "deploy", "run", "1", "1.0", "--scheme", "Fixture", "--platform", "iOS",
            "--export-options-plist", fixture.url("ExportOptions.plist").path
        ]
        let help = try fixture.executor(["deploy", "run", "--help"])
        #expect(help.status == 0)
        #expect(help.output.contains("--keychain"))
        let name = "executor-missing-" + UUID().uuidString
        let result = try fixture.executor(deploy + ["--keychain", name, "--keychain-password", "fixture"])
        #expect(result.status != 0)
        #expect(result.output.contains("Keychain \"\(name)\" does not exist"), "\(result.output)")
        let install = [
            "security", "match", "install", "remote-storage", "com.example.app",
            "--endpoint", "http://127.0.0.1:1"
        ]
        for flags in [[], ["--keychain", "login"]] {
            let rejected = try fixture.executor(install + flags, environment: [
                "AWS_ACCESS_KEY_ID": "fixture", "AWS_SECRET_ACCESS_KEY": "fixture",
                "AWS_BUCKET_NAME": "fixture", "AWS_REGION": "us-west-2", "ENCRYPTION_SECRET": "fixture"
            ])
            #expect(rejected.status != 0)
            #expect(rejected.output.contains("dedicated name"), "\(rejected.output)")
        }
    }

#if os(macOS)
    @Test(arguments: [
        ("expired", "is expired"),
        ("invalid-uuid", "Invalid UUID"),
        ("missing-cert", "No matching certificates"),
        ("missing-profile", "No provisioning profiles")
    ])
    func remoteInstallAuditsButRejectsInvalidBatchBeforeKeychainCreation(
        scenario: String,
        expectedError: String
    ) throws {
        let fixture = try Fixture("Signing")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let server = Process()
        server.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        server.arguments = ["expired_profile_server.py", scenario]
        server.currentDirectoryURL = fixture.directory
        let portPipe = Pipe()
        server.standardOutput = portPipe
        server.standardError = FileHandle.nullDevice
        try server.run()
        defer {
            if server.isRunning {
                server.terminate()
            }
            server.waitUntilExit()
        }
        let port = String(decoding: portPipe.fileHandleForReading.availableData, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let endpoint = try #require(Int(port))
        let name = "executor-preflight-\(UUID().uuidString)"
        let args = [
            "security", "match", "install", "remote-storage", "com.example.app",
            "--type", "AppStore", "--platform", "iOS", "--keychain", name,
            "--directory", fixture.directory.path, "--endpoint", "http://127.0.0.1:\(endpoint)"
        ]
        let environment: [String: String?] = [
            "AWS_ACCESS_KEY_ID": "fixture", "AWS_SECRET_ACCESS_KEY": "fixture",
            "AWS_BUCKET_NAME": "fixture", "AWS_REGION": "us-west-2",
            "KEYCHAIN_PASSWORD": "fixture", "P12_PASSWORD": "fixture", "ENCRYPTION_SECRET": "fixture"
        ]
        let before = try userKeychainSearchList(fixture)
        let security = URL(fileURLWithPath: "/usr/bin/security")
        let defaultArgs = ["default-keychain", "-d", "user"]
        let originalDefault = try fixture.run(security, defaultArgs).output
        let audit = try fixture.executor(args + ["--dry-run"], environment: environment)
        #expect(audit.status == 0, "\(audit.output)")
        let count = scenario.hasPrefix("missing-") ? 1 : 2
        #expect(audit.output.contains("\(count) file(s) fetched"), "\(audit.output)")
        let auditRequests = ["LIST"] + Array(repeating: "GET", count: count)
        #expect(fixture.contents("requests.txt").components(separatedBy: "\n")
            .dropLast() == auditRequests[...])

        let install = try fixture.executor(args, environment: environment)
        #expect(install.status != 0)
        #expect(install.output.contains(expectedError), "\(install.output)")
        let installRequests = count == 2 ? auditRequests : ["LIST"]
        let requests = fixture.contents("requests.txt").split(separator: "\n").map(String.init)
        #expect(requests == auditRequests + installRequests)
        if scenario == "invalid-uuid" {
            let profiles = [
                "security", "match", "profiles", "remote-storage", "com.example.app",
                "--type", "AppStore", "--platform", "iOS", "--directory", fixture.directory.path,
                "--endpoint", "http://127.0.0.1:\(endpoint)"
            ]
            let preview = try fixture.executor(profiles + ["--dry-run"], environment: environment)
            #expect(preview.status == 0, "\(preview.output)")
            let result = try fixture.executor(profiles, environment: environment)
            #expect(result.status != 0)
            #expect(result.output.contains(expectedError), "\(result.output)")
            let files = try FileManager.default.contentsOfDirectory(atPath: fixture.directory.path)
            #expect(!files.contains { $0.hasPrefix("executor-") })
        }
        #expect(try userKeychainSearchList(fixture) == before)
        #expect(try fixture.run(security, defaultArgs).output == originalDefault)
        let path = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Keychains/\(name).keychain-db")
        #expect(!FileManager.default.fileExists(atPath: path.path))
    }

    /// Creates a throwaway keychain and checks the user's keychain search list is left as it was.
    @Test
    func keychainLifecycle() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let name = "executor-integration-\(UUID().uuidString.prefix(8))"
        let searchListBefore = try userKeychainSearchList(fixture)
        let security = URL(fileURLWithPath: "/usr/bin/security")
        let defaultArgs = ["default-keychain", "-d", "user"]
        let originalDefault = try fixture.run(security, defaultArgs).output
        let create = try fixture.executor(["security", "keychain", "create", name, "--password", "fixture"])
        try #require(create.status == 0, "\(create.output)")
        defer { _ = try? fixture.executor(["security", "keychain", "delete", name]) }

        let listCerts = try fixture.executor(["security", "keychain", "list-certs", name])
        #expect(listCerts.status == 0, "\(listCerts.output)")
        #expect(listCerts.output.contains("0 identities"), "\(listCerts.output)")

        #expect(try fixture.executor(["security", "keychain", "lock", name]).status == 0)
        let unlock = try fixture.executor(["security", "keychain", "unlock", name, "--password", "fixture"])
        #expect(unlock.status == 0, "\(unlock.output)")

        let find = try fixture.executor(["security", "keychain", "find", name, "--cert-name", "No Such Cert"])
        #expect(find.status != 0, "\(find.output)")

        let deploy = try fixture.executor([
            "deploy", "run", "1", "1.0", "--scheme", "Fixture", "--keychain", name,
            "--keychain-password", "fixture", "--export-options-plist",
            fixture.url("ExportOptions.plist").path
        ])
        #expect(deploy.status != 0)
        #expect(deploy.output.contains("No valid signing identity"), "\(deploy.output)")

        let keychainFile = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Keychains/\(name).keychain-db")
        let archive = try fixture.executor(
            [
                "xcodebuild",
                "archive",
                "--scheme",
                "CalculatorApp",
                "--keychain",
                name,
                "Calculator.xcodeproj"
            ],
            environment: ["KEYCHAIN_PASSWORD": "fixture"]
        )
        #expect(archive.status != 0)
        #expect(archive.output.contains("No valid signing identity"), "\(archive.output)")
        #expect(archive.output.contains(keychainFile.path), "\(archive.output)")
        #expect(deploy.output.contains(keychainFile.path), "\(deploy.output)")

        let delete = try fixture.executor(["security", "keychain", "delete", name])
        let retry = try fixture.executor(["security", "keychain", "delete", name])
        #expect(retry.status == 0, "\(retry.output)")
        #expect(delete.status == 0, "\(delete.output)")
        #expect(!FileManager.default.fileExists(atPath: keychainFile.path))
        #expect(try userKeychainSearchList(fixture) == searchListBefore)
        #expect(try fixture.run(security, defaultArgs).output == originalDefault)
    }

    private func userKeychainSearchList(_ fixture: Fixture) throws -> String {
        try fixture.run(URL(fileURLWithPath: "/usr/bin/security"), ["list-keychains", "-d", "user"]).output
    }
#endif
}
