#if os(macOS)
import Foundation
import Testing

private let failFlag = "OTHER_SWIFT_FLAGS=$(inherited) -DFIXTURE_FAIL"
/// A failing simulator test otherwise runs `simctl diagnose`, which can take up to 10 minutes.
private let noDiagnostics = ["-collect-test-diagnostics", "never"]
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

        let junit = try testReport(fixture)
        #expect(junit.contains(#"<testsuites tests="3" failures="0""#), "\(junit)")
    }

    @Test
    func failingTestFails() throws {
        let (fixture, result) = try run("test", extra: ["--", failFlag] + noDiagnostics)
        #expect(result.status != 0)
        #expect(result.output.contains("fixture failure"), "\(result.output)")

        let junit = try testReport(fixture)
        #expect(junit.contains(#"<testsuites tests="5""#), "\(junit)")
        #expect(!junit.contains(#"<testsuites tests="5" failures="0""#), "\(junit)")
        #expect(junit.contains("fixture failure"), "\(junit)")
    }

    /// `executor test report` on the run's DerivedData; returns the JUnit XML.
    private func testReport(_ fixture: Fixture) throws -> String {
        try FileManager.default.createDirectory(at: fixture.url("reports"), withIntermediateDirectories: true)
        let result = try fixture.executor(["test", "report", "DerivedData", "--output-path", "reports"])
        #expect(result.status == 0, "\(result.output)")
        return fixture.contents("reports/junit.xml")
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

    @Test
    func listsSchemes() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(["xcodebuild", "scheme", "Calculator.xcodeproj"])
        #expect(result.status == 0, "\(result.output)")
        #expect(result.output.contains("CalculatorApp"), "\(result.output)")
        #expect(result.output.contains("CalculatorKit"), "\(result.output)")
    }

    @Test
    func listsSimulatorDestinations() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(["xcodebuild", "destination", "simulator", "--platform", "iOS"])
        #expect(result.status == 0, "\(result.output)")
        #expect(result.output.contains("id="), "\(result.output)")
        #expect(!result.output.contains("N/A"), "\(result.output)")
        #expect(result.output.contains("iOS "), "\(result.output)")
    }

    @Test
    func generatesDocumentation() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(
            [
                "xcodebuild",
                "docc",
                "--scheme",
                "CalculatorKit",
                "--platform",
                "iOS",
                "--derived-data",
                "DerivedData",
                "Calculator.xcodeproj"
            ]
        )
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.fileExists("public/documentation/calculatorkit"))
    }

    @Test
    func archivesTheApp() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let arguments = [
            "xcodebuild", "archive", "--scheme", "CalculatorApp", "--platform", "iOS", "--derived-data",
            "DerivedData",
            "--archive-path", "Archives", "--endpoint", "http://localhost", "--client-timeout", "1",
            "Calculator.xcodeproj"
        ]
        let result = try fixture.executor(arguments, environment: Integration.fakeAWSEnvironment)
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture
            .fileExists("Archives/CalculatorApp_iOS.xcarchive/Products/Applications/CalculatorApp.app"))

        withKnownIssue("#35: archive requires AWS credentials without --keychain") {
            let local = try fixture.executor(arguments, environment: Integration.noAWSEnvironment)
            #expect(local.status == 0, "\(local.output)")
        }
    }

    @Test
    func exportsTheTestRunner() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(
            [
                "xcodebuild",
                "export-xctrunner",
                "--scheme",
                "CalculatorKit",
                "--platform",
                "iOS",
                "--derived-data",
                "DerivedData",
                "--export-archive-path",
                "Runner",
                "--archive-name",
                "1.0.0",
                "--endpoint",
                "http://localhost",
                "--client-timeout",
                "1",
                "Calculator.xcodeproj"
            ],
            environment: Integration.fakeAWSEnvironment
        )
        #expect(result.status == 0, "\(result.output)")
        #expect(result.output.contains("Test Build Succeeded"), "\(result.output)")
        #expect(fixture.fileExists("Runner/CalculatorKit/CalculatorKit.xctestrun"))
        #expect(fixture.fileExists("Runner/1.0.0.aar"))
    }

    @Test
    func setsBuildNumber() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(["deploy", "version", "new-build-number", "42"])
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.contents("Calculator.xcodeproj/project.pbxproj")
            .contains("CURRENT_PROJECT_VERSION = 42;"))
    }

    @Test
    func setsMarketingVersion() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(["deploy", "version", "new-marketing-version", "2.0.0"])
        #expect(result.status == 0, "\(result.output)")
        withKnownIssue("#34: MARKETING_VERSION is not updated") {
            #expect(fixture.contents("Calculator.xcodeproj/project.pbxproj")
                .contains("MARKETING_VERSION = 2.0.0;"))
        }
    }
}

/// `executor xcodebuild build|test spm` on `Fixtures/SPM/Calculator` (xcodebuild on a package).
@Suite(.enabled(if: Integration.isEnabled), .serialized)
struct XcodeSwiftPackageCommandsTests {
    /// Runs from the fixture's parent directory with the package path as `<path>`, so `<path>` is honoured.
    private func run(
        _ action: String,
        options: [String] = [],
        xcodebuildArguments: [String] = []
    ) throws -> (Fixture, CommandResult) {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(
            [
                "xcodebuild",
                action,
                "spm",
                "--platform",
                "iOS",
                "--derived-data",
                fixture.url("DerivedData").path
            ]
                + options + [fixture.directory.path] + xcodebuildArguments,
            workingDirectory: fixture.directory.deletingLastPathComponent()
        )
        return (fixture, result)
    }

    @Test
    func missingPackageFailsWithAClearError() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try fixture.executor(["xcodebuild", "build", "spm", "--platform", "iOS", "."])
        #expect(result.status != 0)
        #expect(result.output.contains("No Package.swift"), "\(result.output)")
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
        let (_, result) = try run("test", xcodebuildArguments: [failFlag] + noDiagnostics)
        #expect(result.status != 0)
        #expect(result.output.contains("fixture failure"), "\(result.output)")
    }

    @Test
    func generatesDocumentation() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(
            [
                "xcodebuild",
                "docc",
                "--scheme",
                "Calculator",
                "--platform",
                "iOS",
                "--derived-data",
                "DerivedData"
            ]
        )
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.fileExists("public/documentation/calculator"))
        #expect(fixture.fileExists("public/documentation/calculatorcore"))
    }

    @Test
    func generatesMultiPlatformDocumentation() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(
            [
                "xcodebuild",
                "docc-multiplatform",
                "--scheme",
                "Calculator",
                "--platform",
                "iOS",
                "--platform",
                "macOS",
                "--derived-data",
                "DerivedData"
            ]
        )
        #expect(result.status == 0, "\(result.output)")
        #expect(fixture.fileExists("public/documentation/calculator"))
    }
}
#endif
