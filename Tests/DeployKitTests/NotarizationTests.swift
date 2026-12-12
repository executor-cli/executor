import CommandLineKit
import CommandLineKitTesting
import ExecutorCore
import Foundation
import Testing
@testable import DeployKit

struct NotarizationTests {
    @Test
    func submitsJSONThenStaplesAndValidates() async throws {
        let response = #"{"status":"Accepted","id":"fixture","message":"OK"}"#
        let runner = CommandLineRunnerStub(results: [
            .init(exitCode: 0, stdout: Data("/tools/notarytool\n".utf8)),
            .init(exitCode: 0, stdout: Data(response.utf8)),
            .init(exitCode: 0, stdout: Data("/tools/stapler\n".utf8)),
            .success, .success
        ])
        let file = AbsolutePath.temporary.appending(component: "Example.pkg")
        let auth = XcodeAuth(
            issuerID: "issuer",
            privateKeyID: "fixture",
            privateKey: "private-key-material",
            appleAPITokenDirectory: .temporary
        )
        try await CommandRunner.$current.withValue(runner) {
            let tool = NotaryToolOperationFactory.make(verbose: true)
            try await tool.submitAndCheckAcceptance(file, auth: auth, log: nil)
            try await StaplerOperationFactory.make().staple(exportFile: file, verbose: false)
        }
        let commands = await runner.commands
        try #require(commands.count == 5)
        let submit = commands[1]
        #expect(submit.executable == "/tools/notarytool")
        #expect(submit.arguments.starts(with: ["submit", file.pathString, "--wait"]))
        #expect(submit.arguments.contains("json"))
        #expect(submit.arguments.contains(auth.authKeyP8File.pathString))
        #expect(!submit.arguments.contains("--progress"))
        #expect(!submit.arguments.contains(auth.privateKey))
        #expect(commands[3].arguments == ["staple", file.pathString])
        #expect(commands[4].arguments == ["validate", file.pathString])
    }

    @Test
    func ticketValidationFailurePropagates() async {
        let runner = CommandLineRunnerStub(results: [
            .init(exitCode: 0, stdout: Data("/tools/stapler".utf8)),
            .success,
            .init(exitCode: 65, stderr: Data("ticket invalid".utf8))
        ])
        await CommandRunner.$current.withValue(runner) {
            await #expect(throws: CommandError.self) {
                try await StaplerOperationFactory.make().staple(exportFile: .temporary, verbose: false)
            }
        }
    }

    @Test
    func diagnosticsRedactToolSecrets() {
        let output = """
        Failure --auth-token token-value --auth-string "private value"
        Authorization: Bearer bearer-value
        {"key":"json-value"}
        -----BEGIN PRIVATE KEY-----
        secret-material
        -----END PRIVATE KEY-----
        """
        let error = CommandError.nonZeroExit(.init(exitCode: 17, stderr: Data(output.utf8)))
        let message = DeploymentDiagnostic.message(error)
        #expect(message.contains("exit 17"))
        #expect(message.contains("Failure"))
        for secret in ["token-value", "private value", "bearer-value", "json-value", "secret-material"] {
            #expect(!message.contains(secret))
        }
    }
}
