#if os(macOS)
import Foundation
import Testing

/// How `executor xcodebuild` prints and logs (`Sources/XcodeBuild/CommandShellOutput`), on the Xcode fixture.
@Suite(.enabled(if: Integration.isEnabled), .serialized)
struct XcodeBuildOutputTests {
    private static let buildError = "OTHER_SWIFT_FLAGS=$(inherited) -DFIXTURE_BUILD_ERROR -DFIXTURE_WARNING"
    private static let errorMessage = "cannot convert value of type 'String' to specified type 'Int'"

    private func build(
        _ fixture: Fixture,
        options: [String] = [],
        buildSettings: [String] = [buildError],
        environment: [String: String?] = ["GITHUB_ACTIONS": nil, "GITLAB_CI": nil, "NO_COLOR": nil]
    ) throws -> CommandResult {
        try fixture.executor(
            [
                "xcodebuild",
                "build",
                "xcode",
                "Calculator.xcodeproj",
                "--scheme",
                "CalculatorKit",
                "--platform",
                "iOS",
                "--derived-data",
                "DerivedData"
            ] + options + ["--"] + buildSettings,
            environment: environment
        )
    }

    @Test
    func buildErrorEndsWithASummaryAndAShortError() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try build(fixture)

        #expect(result.status != 0)
        #expect(
            result.output.contains("── BUILD FAILED · 1 error · 0 test failures · 1 warning"),
            "\(result.output)"
        )
        #expect(
            result.output.contains("CalculatorKit/Arithmetic.swift:21:30: \(Self.errorMessage)"),
            "\(result.output)"
        )
        #expect(
            result.output.contains("xcodebuild exited with 65 (BUILD FAILED): 1 error(s)"),
            "\(result.output)"
        )
        #expect(
            !result.output.contains("Command exited with status"),
            "stderr dumped again:\n\(result.output)"
        )
        // The source line under the error is shown, not the first lines of the snippet.
        #expect(result.output.contains("let fixtureBuildError: Int = \"not an int\""), "\(result.output)")
    }

    @Test
    func gitHubActionsGetsAnnotations() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try build(
            fixture,
            environment: ["GITHUB_ACTIONS": "true", "GITLAB_CI": nil, "NO_COLOR": nil]
        )
        #expect(result.output.contains("::error file="), "\(result.output)")
        #expect(result.output.contains(",line=21,col=30::"), "\(result.output)")
        #expect(result.output.contains("::warning file="), "\(result.output)")
    }

    @Test
    func pipedOutputHasNoColors() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try build(fixture)
        #expect(!result.output.contains("\u{1B}["), "ANSI escape codes in a non-terminal output")
    }

    @Test
    func gitLabGetsColorsAndTheSameSummary() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let result = try build(
            fixture,
            environment: ["GITHUB_ACTIONS": nil, "GITLAB_CI": "true", "NO_COLOR": nil]
        )
        #expect(result.output.contains("\u{1B}["), "GitLab job logs render ANSI colors")
        #expect(!result.output.contains("::error file="), "\(result.output)")
        #expect(
            result.output.contains("── BUILD FAILED · 1 error · 0 test failures · 1 warning"),
            "\(result.output)"
        )
    }

    @Test
    func quietKeepsTheErrorAndDropsTheNoise() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let full = try build(fixture)
        let quiet = try build(fixture, options: ["--quiet"])
        #expect(quiet.output.contains(Self.errorMessage), "\(quiet.output)")
        #expect(
            quiet.output.count < full.output.count / 2,
            "quiet: \(quiet.output.count), full: \(full.output.count)"
        )
    }

    @Test
    func quieterKeepsOnlyTheError() throws {
        let fixture = try Fixture("Xcode/Calculator")
        let full = try build(fixture)
        let quieter = try build(fixture, options: ["--quieter"])
        #expect(quieter.output.contains(Self.errorMessage), "\(quieter.output)")
        #expect(!quieter.output.contains("Compiling"), "\(quieter.output)")
        #expect(
            quieter.output.count < full.output.count / 2,
            "quieter: \(quieter.output.count), full: \(full.output.count)"
        )
    }

    @Test
    func logIsReplacedByEachRunAndKeepsTheRawOutput() throws {
        let fixture = try Fixture("Xcode/Calculator")
        _ = try build(fixture, options: ["--log-path", "logs/build.log"])
        let failedLog = fixture.contents("logs/build.log")
        #expect(failedLog.contains("error: \(Self.errorMessage)"))
        #expect(failedLog.contains("SwiftCompile normal"), "raw (unformatted) lines are kept")

        let success = try build(fixture, options: ["--log-path", "logs/build.log"], buildSettings: [])
        #expect(success.status == 0, "\(success.output)")
        #expect(!fixture.contents("logs/build.log").contains(Self.errorMessage))
        #expect(fixture.contents("logs/build.log").contains("** BUILD SUCCEEDED **"))
    }
}
#endif
