import CommandLineKit
import ExecutorCore
import Foundation

struct CommandRunnerServiceXcrun: CommandRunnerService {
    let verbose: Bool

    func xccov(_ xcresultFile: AbsolutePath) async throws -> XcodeBuildCoverage {
        let xccov = try await findTool("xccov")

        return try await decode(
            XcodeBuildCoverage.self,
            from: .init(xccov, arguments: ["view", "--report", "--json", xcresultFile.pathString])
        )
    }

    func export(
        executorPackageTests: AbsolutePath,
        objects: [AbsolutePath],
        instrProfile: AbsolutePath,
        ignoreFilenameRegex: String
    ) async throws -> SwiftCoverageReport {
        // Example: "/Users/amine/homebrew/opt/llvm/bin/llvm-cov"
        let llvmCov = try await findTool("llvm-cov")

        let command = CommandRunner.Command(
            llvmCov,
            arguments: [
                "export",
                executorPackageTests.pathString
            ] + objects.flatMap { ["-object", $0.pathString] } + [
                "-instr-profile=\(instrProfile.pathString)",
                "-ignore-filename-regex=\(ignoreFilenameRegex)",
                "--format=text"
            ]
        )
        if verbose {
            print(([command.executable] + command.arguments).joined(separator: " "))
        }

        return try await decode(SwiftCoverageReport.self, from: command)
    }

    private func findTool(_ name: String) async throws -> String {
        let result = try await CommandRunner.run(.init("/usr/bin/xcrun", arguments: ["--find", name]))
        return CommandOutputHandlerString().handleOutput(result.stdout)
    }

    private func decode<Model: Decodable & Sendable>(
        _ type: Model.Type,
        from command: CommandRunner.Command
    ) async throws -> Model {
        let result = try await CommandRunner.run(command)
        return try CommandOutputHandlerCodable(type: type).handleOutput(result.stdout)
    }
}
