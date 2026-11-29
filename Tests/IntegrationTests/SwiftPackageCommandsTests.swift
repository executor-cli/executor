import Foundation
import Testing

/// `executor swift build|test` on `Fixtures/SPM/Calculator` (macOS and Linux).
@Suite(.enabled(if: Integration.isEnabled), .serialized)
struct SwiftPackageCommandsTests {
    @Test
    func buildSucceeds() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "build"])
        #expect(result.status == 0, "\(result.output)")
    }

    @Test
    func buildErrorFails() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "build", "-Xswiftc", "-DFIXTURE_BUILD_ERROR"])
        #expect(result.status != 0)
        #expect(
            result.output.contains("cannot convert value of type 'String' to specified type 'Int'"),
            "\(result.output)"
        )
    }

    @Test
    func buildWarningSucceedsAndIsReported() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "build", "-Xswiftc", "-DFIXTURE_WARNING"])
        #expect(result.status == 0, "\(result.output)")
        #expect(result.output.contains("fixture warning"), "\(result.output)")
    }

    @Test
    func succeedsAndWritesLog() throws {
        let fixture = try Fixture("SPM/Calculator")
        let logs = fixture.url("logs")
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        let result = try fixture.executor(["swift", "test", "--creation-logs-path", logs.path])
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.fileExists("logs/log.log"))
    }

    @Test
    func failingTestFails() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "test", "-Xswiftc", "-DFIXTURE_FAIL"])
        #expect(result.status != 0)
        #expect(result.output.contains("fixture failure"), "\(result.output)")
    }

    @Test
    func filterIsPassedThrough() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor([
            "swift",
            "test",
            "-Xswiftc",
            "-DFIXTURE_FAIL",
            "--filter",
            "testAdd"
        ])
        #expect(result.status == 0, "\(result.output)")
    }

    @Test
    func codeCoverageIsGenerated() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["swift", "test", "--enable-code-coverage"])
        #expect(result.status == 0, "\(result.output)")
        #expect(!fixture.files(under: ".build", endingWith: "codecov/Calculator.json").isEmpty)
    }
}
