import CommandLineKit
import CommandLineKitTesting
import Foundation
import Testing
@testable import DeployKit

struct AltoolRunnerTests {
    @Test
    func validationReportsRedactedOutputAndExitCode() async {
        let runner = CommandLineRunnerStub(results: [
            .init(exitCode: 0, stdout: Data("/tools/altool".utf8)),
            .init(
                exitCode: 65,
                stdout: Data("Failed to validate package. example-key".utf8),
                stderr: Data((String(repeating: ".", count: 5_000) + "ERROR ITMS-12345 --apiIssuer hidden")
                    .utf8)
            )
        ])
        await CommandRunner.$current.withValue(runner) {
            do {
                try await AltoolRunner.stream(["--validate-app"], secrets: ["example-key"], verbose: false)
                Issue.record("Expected validation to fail")
            } catch {
                let message = DeploymentDiagnostic.message(error)
                #expect(message.contains("altool exit 65"))
                #expect(message.contains("stderr:"))
                #expect(message.contains("ERROR ITMS-12345"))
                #expect(message.contains("stdout: Failed to validate package."))
                #expect(!message.contains("example-key"))
                #expect(!message.contains("hidden"))
            }
        }
    }

    @Test
    func retriesOnlyValidationAfterTimeout() async throws {
        let runner = CommandLineRunnerStub(results: [
            .init(exitCode: 0, stdout: Data("/tools/altool".utf8)),
            .init(exitCode: 1, stderr: Data("NSURLErrorDomain Code=-1001".utf8)),
            .success
        ])
        try await CommandRunner.$current.withValue(runner) {
            try await AltoolRunner.stream(
                ["--validate-app"],
                secrets: [],
                verbose: false,
                validationRetries: 3
            )
        }
        let commands = await runner.commands
        #expect(commands.map(\.arguments) == [["-f", "altool"], ["--validate-app"], ["--validate-app"]])
    }

    @Test(arguments: [
        ("--validate-app", "The request timed out", 1, 2),
        ("--validate-app", "HTTP 503", 0, 1),
        ("--validate-app", "ERROR ITMS-90035: Invalid Signature", 3, 1),
        ("--validate-app", "HTTP 503 earlier\nMissing launch screen. iris-code : 90870", 3, 1),
        ("--validate-app", "Failed to validate package.", 3, 1),
        ("--upload-app", "The request timed out", 3, 1)
    ])
    func limitsRetries(action: String, message: String, retries: Int, attempts: Int) async {
        let runner = CommandLineRunnerStub { command in
            if command.arguments.first == "-f" {
                return .init(exitCode: 0, stdout: Data("/tools/altool".utf8))
            }
            return .init(exitCode: 1, stdout: Data(message.utf8))
        }
        await CommandRunner.$current.withValue(runner) {
            await #expect(throws: (any Error).self) {
                try await AltoolRunner.stream(
                    [action],
                    secrets: [],
                    verbose: false,
                    validationRetries: UInt(retries)
                )
            }
        }
        let commands = await runner.commands
        #expect(commands.count(where: { $0.arguments == [action] }) == attempts)
    }
}
