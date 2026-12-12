import Foundation

/// Runs the real `executor` binary against copies of the projects in `Fixtures/`.
///
/// Opt-in: set `EXECUTOR_INTEGRATION_TESTS=1` (`mise run test-integration` does it). `EXECUTOR_BIN` overrides
/// the binary, which defaults to `.build/debug/executor`.
enum Integration {
    static let environment = ProcessInfo.processInfo.environment

    static let isEnabled = environment["EXECUTOR_INTEGRATION_TESTS"] == "1"

    /// macOS test destinations need `testmanagerd`, which sandboxed or headless sessions lack.
    static let isMacOSDestinationEnabled = isEnabled &&
        environment["EXECUTOR_INTEGRATION_SKIP_MACOS_DESTINATION"] != "1"

    static let packageRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // Support
        .deletingLastPathComponent() // IntegrationTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent()

    /// Set by the release workflow to the tag being released.
    static let expectedVersion = environment["EXECUTOR_EXPECTED_VERSION"]

    static let noAWSEnvironment: [String: String?] = [
        "AWS_ACCESS_KEY_ID": nil,
        "AWS_SECRET_ACCESS_KEY": nil,
        "AWS_BUCKET_NAME": nil,
        "AWS_S3_ENDPOINT": nil
    ]

    static var executorBinary: URL {
        if let path = environment["EXECUTOR_BIN"] {
            return URL(fileURLWithPath: path)
        }
        return packageRoot.appending(path: ".build/debug/executor")
    }
}

struct CommandResult {
    let status: Int32
    let output: String
}

/// A fixture copied to a fresh temporary directory, so tests never build inside `Fixtures/`.
struct Fixture {
    let directory: URL

    init(
        _ relativePath: String,
        fixturesRoot: URL = Integration.packageRoot.appending(path: "Fixtures")
    ) throws {
        let source = fixturesRoot.appending(path: relativePath)
        let parent = FileManager.default.temporaryDirectory
            .appending(path: "executor-fixtures")
            .appending(path: UUID().uuidString)
        self.directory = parent.appending(path: source.lastPathComponent)
        let manager = FileManager.default
        if relativePath == "Xcode/Calculator" {
            // Only stage the unsigned project and sources. Deployment credentials and archives stay local.
            try manager.createDirectory(at: directory, withIntermediateDirectories: true)
            for input in ["Calculator.xcodeproj", "CalculatorApp", "CalculatorKit", "CalculatorKitTests"] {
                try manager.copyItem(at: source.appending(path: input), to: directory.appending(path: input))
            }
        } else {
            try manager.createDirectory(at: parent, withIntermediateDirectories: true)
            try manager.copyItem(at: source, to: directory)
            try? manager.removeItem(at: directory.appending(path: ".build"))
        }
    }

    /// Line coverage report (`xccov`) of the only `.xcresult` under `relativePath`.
    func xcodeCoverageReport(under relativePath: String) throws -> String {
        let bundles = files(under: relativePath, endingWith: ".xcresult")
        guard bundles.count == 1 else { return "expected one xcresult, found \(bundles)" }

        let result = try run(
            URL(fileURLWithPath: "/usr/bin/xcrun"),
            [
                "xccov",
                "view",
                "--report",
                "--only-targets",
                url(relativePath).appending(path: bundles[0]).path
            ]
        )
        return result.output
    }

    func url(_ relativePath: String) -> URL {
        directory.appending(path: relativePath)
    }

    func fileExists(_ relativePath: String) -> Bool {
        FileManager.default.fileExists(atPath: url(relativePath).path)
    }

    func contents(_ relativePath: String) -> String {
        (try? String(contentsOf: url(relativePath), encoding: .utf8)) ?? ""
    }

    /// Paths (relative to the fixture) of every file under `relativePath` whose name ends with `suffix`.
    func files(under relativePath: String = ".", endingWith suffix: String) -> [String] {
        let root = url(relativePath)
        guard let enumerator = FileManager.default.enumerator(atPath: root.path) else { return [] }

        return enumerator.compactMap { $0 as? String }.filter { $0.hasSuffix(suffix) }
    }

    /// Runs `executor <arguments>` (by default in the fixture directory); stdout and stderr are merged.
    /// - Parameter environment: Overrides of the inherited environment; `nil` removes the variable.
    func executor(
        _ arguments: [String],
        environment: [String: String?] = [:],
        workingDirectory: URL? = nil
    ) throws -> CommandResult {
        try run(
            Integration.executorBinary,
            arguments,
            environment: environment,
            workingDirectory: workingDirectory
        )
    }

    /// Runs any tool with the fixture as working directory; stdout and stderr are merged.
    func run(
        _ executable: URL,
        _ arguments: [String],
        environment: [String: String?] = [:],
        workingDirectory: URL? = nil
    ) throws -> CommandResult {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        if !environment.isEmpty {
            var merged = ProcessInfo.processInfo.environment
            for (key, value) in environment {
                merged[key] = value
            }
            process.environment = merged
        }
        process.currentDirectoryURL = workingDirectory ?? directory
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        process.standardInput = FileHandle.nullDevice
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return CommandResult(status: process.terminationStatus, output: String(decoding: data, as: UTF8.self))
    }
}
