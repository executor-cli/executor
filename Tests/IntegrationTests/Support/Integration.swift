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

    init(_ relativePath: String) throws {
        let source = Integration.packageRoot.appending(path: "Fixtures").appending(path: relativePath)
        let parent = FileManager.default.temporaryDirectory
            .appending(path: "executor-fixtures")
            .appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        self.directory = parent.appending(path: source.lastPathComponent)
        try FileManager.default.copyItem(at: source, to: directory)
        try? FileManager.default.removeItem(at: directory.appending(path: ".build"))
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

    /// Paths (relative to the fixture) of every file under `relativePath` whose name ends with `suffix`.
    func files(under relativePath: String = ".", endingWith suffix: String) -> [String] {
        let root = url(relativePath)
        guard let enumerator = FileManager.default.enumerator(atPath: root.path) else { return [] }

        return enumerator.compactMap { $0 as? String }.filter { $0.hasSuffix(suffix) }
    }

    /// Runs `executor <arguments>` with the fixture as working directory; stdout and stderr are merged.
    func executor(_ arguments: [String]) throws -> CommandResult {
        try run(Integration.executorBinary, arguments)
    }

    /// Runs any tool with the fixture as working directory; stdout and stderr are merged.
    func run(_ executable: URL, _ arguments: [String]) throws -> CommandResult {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = directory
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
