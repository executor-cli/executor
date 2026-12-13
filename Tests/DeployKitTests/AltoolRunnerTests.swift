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
}
