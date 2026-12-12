import Foundation
import Testing

@Suite(.enabled(if: Integration.isEnabled))
struct GitMatchTests {
    @Test(arguments: ["install", "certs", "profiles"])
    func gitIsOptional(_ command: String) throws {
        let fixture = try Fixture("SPM/Calculator")
        let args = ["security", "match", command]
        let help = try fixture.executor(args + ["--help"])
        #expect(help.output.contains("AWS S3 (default)"))
        let git = try fixture.executor(args + ["git", "--help"])
        #expect(git.status == 0)
        #expect(git.output.contains("--access-token-env"))
        #expect(git.output.contains("--branch"))
    }

    @Test
    func invalidRepositoryCleansWorkspace() throws {
        let fixture = try Fixture("SPM/Calculator")
        let manager = FileManager.default
        let root = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try manager.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? manager.removeItem(at: root) }
        let result = try fixture.executor(
            [
                "security", "match", "install", "git", "--team-id", "TEAM", "com.example.app",
                "--repository", "git@example.invalid:signing", "--directory", root.path, "--dry-run"
            ],
            environment: ["ENCRYPTION_SECRET": "fake-secret", "MATCH_GIT_ACCESS_TOKEN": "fixture-token"]
        )
        #expect(result.status != 0)
        #expect(result.output.contains("HTTPS"), "\(result.output)")
        #expect(!result.output.contains("fixture-token"))
        #expect(try manager.contentsOfDirectory(atPath: root.path).isEmpty)
    }
}
