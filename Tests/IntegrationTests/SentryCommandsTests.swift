import Foundation
import Testing

@Suite(.enabled(if: Integration.isEnabled))
struct SentryCommandsTests {
    private let arguments = ["deploy", "sentry", "new", "1", "1.0", "--sentry-project-id", "fixture"]

    /// CommandLineKit checks standard installation directories even with a private PATH.
    @Test(.enabled(if: ![
        "/usr/local/bin", "/opt/homebrew/bin", "/opt/homebrew/sbin", "/opt/local/bin", "/snap/bin",
        "/usr/bin", "/bin", "/usr/sbin", "/sbin"
    ].contains { FileManager.default.isExecutableFile(atPath: $0 + "/sentry-cli") }))
    func missingSentryLogsAndSucceeds() throws {
        let fixture = try Fixture("SPM/Calculator")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let environment: [String: String?] = [
            "PATH": fixture.directory.path, "HOME": fixture.directory.path,
            "SENTRY_AUTH_TOKEN": nil, "SENTRY_ORGANIZATION": nil
        ]
        let result = try fixture.executor(arguments, environment: environment)
        let message = "sentry-cli not found. Skipping Sentry operations."
        #expect(result.status == 0, "\(result.output)")
        #expect(result.output.contains(message), "\(result.output)")
        #expect(fixture.contents("app.log").contains(message))
        #expect(fixture.contents("app.log").contains("[INFO]"))
        for command in [["deploy", "run"], ["deploy", "notarize", "xcode"]] {
            let result = try fixture.executor(
                command + ["1", "1.0", "--scheme", "Fixture", "--sentry-project-id", "fixture"],
                environment: environment
            )
            #expect(result.output.contains(message))
            #expect(result.status != 0)
            #expect(result.output.contains("notFoundExportOptionsPlist"), "\(result.output)")
        }
    }

    @Test
    func deploymentWithoutProjectDoesNotInvokeSentry() throws {
        let fixture = try Fixture("SPM/Calculator")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let binary = fixture.url("sentry-cli")
        try "#!/bin/sh\necho attempted > attempted\nexit 23"
            .write(to: binary, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: binary.path)
        for command in [["deploy", "run"], ["deploy", "notarize", "xcode"]] {
            for flags in [[], ["--sentry-project-id", "  "]] {
                let result = try fixture.executor(
                    command + ["1", "1.0", "--scheme", "Fixture"] + flags,
                    environment: [
                        "PATH": fixture.directory.path,
                        "SENTRY_AUTH_TOKEN": nil,
                        "SENTRY_ORGANIZATION": nil
                    ]
                )
                #expect(result.status != 0)
                #expect(result.output.contains("notFoundExportOptionsPlist"), "\(result.output)")
                #expect(!fixture.fileExists("attempted"))
                #expect(!result.output.contains("sentry-cli"))
                #expect(fixture.contents("app.log").contains("notFoundExportOptionsPlist"))
            }
        }
    }

    @Test
    func installedSentryPropagatesReleaseFailure() throws {
        let fixture = try Fixture("SPM/Calculator")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let binary = fixture.url("sentry-cli")
        let script = """
        #!/bin/sh
        if [ "$1" = "--version" ]; then exit 0; fi
        echo attempted > attempted
        echo "release rejected $SENTRY_AUTH_TOKEN" >&2
        exit 23
        """
        try script.write(to: binary, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: binary.path)
        let environment = [
            "PATH": fixture.directory.path, "SENTRY_AUTH_TOKEN": "secret-sentry-value",
            "SENTRY_ORGANIZATION": "test"
        ]
        let log = fixture.url("app.log")
        try "previous run\n".write(to: log, atomically: true, encoding: .utf8)
        let result = try fixture.executor(arguments, environment: environment)
        #expect(result.status != 0)
        #expect(fixture.fileExists("attempted"))
        #expect(!result.output.contains("Skipping Sentry"))
        let transcript = fixture.contents("app.log")
        #expect(transcript.hasPrefix("previous run\n"))
        #expect(transcript.components(separatedBy: "release rejected").count == 2)
        for output in [result.output, transcript] {
            #expect(output.contains("release rejected"))
            #expect(output.contains("exit 23"))
            #expect(!output.contains("secret-sentry-value"))
        }
    }
}
