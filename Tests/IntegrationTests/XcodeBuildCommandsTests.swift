#if os(macOS)
import Foundation
import Testing

private let failFlag = "OTHER_SWIFT_FLAGS=$(inherited) -DFIXTURE_FAIL"
private let buildErrorFlag = "OTHER_SWIFT_FLAGS=$(inherited) -DFIXTURE_BUILD_ERROR"

/// `executor xcodebuild build|test xcode` on `Fixtures/Xcode/Calculator`.
@Suite(.enabled(if: Integration.isEnabled), .serialized)
struct XcodeProjectCommandsTests {
    private func run(
        _ action: String,
        platform: String = "iOS",
        extra: [String] = []
    ) throws -> (Fixture, CommandResult) {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(
            [
                "xcodebuild",
                action,
                "xcode",
                "Calculator.xcodeproj",
                "--scheme",
                "CalculatorKit",
                "--platform",
                platform,
                "--derived-data",
                "DerivedData"
            ] + extra
        )
        return (fixture, result)
    }

    @Test
    func buildSucceeds() throws {
        let (_, result) = try run("build")
        #expect(result.status == 0, "\(result.output)")
    }

    @Test
    func buildErrorFails() throws {
        let (_, result) = try run("build", extra: ["--", buildErrorFlag])
        #expect(result.status != 0)
        #expect(
            result.output.contains("cannot convert value of type 'String' to specified type 'Int'"),
            "\(result.output)"
        )
    }

    @Test
    func succeedsWithCoverage() throws {
        let (fixture, result) = try run("test", extra: ["--enable-code-coverage"])
        #expect(result.status == 0, "\(result.output)")
        let report = try fixture.xcodeCoverageReport(under: "DerivedData/Logs/Test")
        #expect(report.contains("CalculatorKit.framework"), "\(report)")
    }

    @Test
    func failingTestFails() throws {
        let (_, result) = try run("test", extra: ["--", failFlag])
        #expect(result.status != 0)
        #expect(result.output.contains("fixture failure"), "\(result.output)")
    }

    @Test
    func unknownSchemeFails() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(
            [
                "xcodebuild",
                "build",
                "xcode",
                "Calculator.xcodeproj",
                "--scheme",
                "Missing",
                "--platform",
                "iOS"
            ]
        )
        #expect(result.status != 0)
        #expect(result.output.contains("Missing"), "\(result.output)")
    }

    @Test(.enabled(if: Integration.isMacOSDestinationEnabled))
    func succeedsOnMacOS() throws {
        let (_, result) = try run("test", platform: "macOS")
        #expect(result.status == 0, "\(result.output)")
    }
}

/// `executor xcodebuild build|test spm` on `Fixtures/SPM/Calculator` (xcodebuild on a package).
@Suite(.enabled(if: Integration.isEnabled), .serialized)
struct XcodeSwiftPackageCommandsTests {
    /// Options must precede the positional `<path>` (currently unused, hence `.`): everything after it goes
    /// to xcodebuild.
    private func run(
        _ action: String,
        options: [String] = [],
        xcodebuildArguments: [String] = []
    ) throws -> (Fixture, CommandResult) {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(
            ["xcodebuild", action, "spm", "--platform", "iOS", "--derived-data", "DerivedData"] + options
                + ["."] + xcodebuildArguments
        )
        return (fixture, result)
    }

    @Test
    func buildSucceeds() throws {
        let (_, result) = try run("build")
        #expect(result.status == 0, "\(result.output)")
    }

    @Test
    func testSucceedsWithCoverage() throws {
        let (fixture, result) = try run("test", options: ["--enable-code-coverage"])
        #expect(result.status == 0, "\(result.output)")
        let report = try fixture.xcodeCoverageReport(under: "DerivedData/Logs/Test")
        #expect(report.contains("CalculatorCore"), "\(report)")
    }

    @Test
    func failingTestFails() throws {
        let (_, result) = try run("test", xcodebuildArguments: [failFlag])
        #expect(result.status != 0)
        #expect(result.output.contains("fixture failure"), "\(result.output)")
    }
}
#endif
