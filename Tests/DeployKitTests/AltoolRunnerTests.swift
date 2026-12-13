import CommandLineKit
import CommandLineKitTesting
import Foundation
import Testing
@testable import DeployKit

struct AltoolRunnerTests {
    private func failure(stdout: Data = Data(), stderr: Data = Data()) async throws -> String {
        let runner = CommandLineRunnerStub(results: [
            .init(exitCode: 0, stdout: Data("/tools/altool\n".utf8)),
            .init(exitCode: 17, stdout: stdout, stderr: stderr)
        ])
        return try await CommandRunner.$current.withValue(runner) {
            do {
                try await AltoolRunner.stream(
                    ["--validate-app", "--apiKey", "example-id"], secrets: ["example-id"], verbose: true
                )
                Issue.record("Expected altool to fail")
                return ""
            } catch let error as AltoolFailure {
                return DeploymentDiagnostic.message(error)
            }
        }
    }

    @Test
    func sanitizesBothStreamsBeforeReporting() async throws {
        let stderr = """
        ERROR ITMS-12345 --apiIssuer secret-issuer --auth-string 'long private key'
        Authorization: Bearer private-token
        -----BEGIN PRIVATE KEY-----
        hidden-material
        -----END PRIVATE KEY-----
        """
        let stdout = """
        Server response for example-id
        {"access_token":"example-token","password":"example-password"}
        Authorization: Basic basic-credential
        """
        let text = try await failure(stdout: Data(stdout.utf8), stderr: Data(stderr.utf8))
        #expect(text.contains("stderr: ERROR ITMS-12345"))
        #expect(text.contains("stdout: Server response"))
        for secret in [
            "secret-issuer", "long private key", "private-token", "hidden-material",
            "example-id", "example-token", "example-password", "basic-credential"
        ] {
            #expect(!text.contains(secret))
        }
    }

    @Test
    func keepsExitStatusAndBothStreamsWhenOutputIsLong() async throws {
        let noise = String(repeating: ".", count: 8_000)
        let message = try await failure(
            stdout: Data("First line\(noise)Last line".utf8),
            stderr: Data("Apple error\(noise)\nERROR ITMS-55555: rejection\n\(noise)Final detail".utf8)
        )
        #expect(message.hasPrefix("altool exit 17"))
        #expect(message.count <= 4_096)
        #expect(message.contains("stderr: Apple error"))
        #expect(message.contains("ITMS-55555: rejection"))
        #expect(message.contains("Final detail"))
        #expect(message.contains("stdout: First line"))
        #expect(message.contains("Last line"))
        #expect(message.contains("truncated"))
    }

    @Test
    func handlesMissingOrMalformedOutput() async throws {
        let empty = try await failure(stderr: Data(" \n".utf8))
        #expect(empty.contains("altool exit 17"))
        #expect(empty.contains("No diagnostic output"))
        let stdout = try await failure(stdout: Data("ITMS-123".utf8) + Data([0xFF]))
        #expect(stdout.contains("stdout: ITMS-123"))
        #expect(!stdout.contains("stderr:"))
        let stderr = try await failure(stderr: Data("Validation error".utf8))
        #expect(stderr.contains("stderr: Validation error"))
        #expect(!stderr.contains("stdout:"))
    }

    @Test
    func successfulValidationAllowsStderrWarnings() async throws {
        let runner = CommandLineRunnerStub(results: [
            .init(exitCode: 0, stdout: Data("/tools/altool".utf8)),
            .init(exitCode: 0, stderr: Data("warning".utf8))
        ])
        try await CommandRunner.$current.withValue(runner) {
            try await AltoolRunner.stream(["--validate-app"], secrets: [], verbose: false)
        }
    }
}
