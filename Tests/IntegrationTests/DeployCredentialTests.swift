import Foundation
import Testing

@Suite(.enabled(if: Integration.isEnabled))
struct DeployCredentialTests {
    @Test
    func tokenCleanupPreservesCallerFiles() throws {
        let fixture = try Fixture("SPM/Calculator")
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let json = #"{"key_id":"FIXTURE","issuer_id":"ID","key":"fixture","duration":1200,"in_house":false}"#
        let key = "AuthKey_FIXTURE.p8"
        try json.write(to: fixture.url("fastlane.json"), atomically: true, encoding: .utf8)
        try "original".write(to: fixture.url(key), atomically: true, encoding: .utf8)
        let args = ["deploy", "apple-token", "resolve"]
        let result = try fixture.executor(args)
        #expect(result.status == 0, "\(result.output)")
        let line = try #require(result.output.split(separator: "\n").first { $0.hasPrefix("p8=") })
        let path = String(line.dropFirst(3))
        #expect(!FileManager.default.fileExists(atPath: path))
        #expect(fixture.contents(key) == "original")
        let collision = try fixture.executor(args + ["--keep-files"])
        #expect(collision.status != 0)
        #expect(collision.output.contains("Refusing to overwrite"), "\(collision.output)")
        #expect(fixture.contents(key) == "original")
        #expect(fixture.contents("fastlane.json") == json)
    }
}
