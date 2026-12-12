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
    func installedSentryPropagatesReleaseFailure() throws {
        let fixture = try Fixture("SPM/Calculator")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let binary = fixture.url("sentry-cli")
        let script = """
        #!/bin/sh
        if [ "$1" = "--version" ]; then exit 0; fi
        echo attempted > attempted
        exit 23
        """
        try script.write(to: binary, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: binary.path)
        let environment = [
            "PATH": fixture.directory.path, "SENTRY_AUTH_TOKEN": "fixture", "SENTRY_ORGANIZATION": "test"
        ]
        let result = try fixture.executor(arguments, environment: environment)
        #expect(result.status != 0)
        #expect(fixture.fileExists("attempted"))
        #expect(!result.output.contains("Skipping Sentry"))
    }
}
