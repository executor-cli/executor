import ArgumentParser
import CodeCoverage
import ExecutorCore
import Foundation
import SwiftPackage

struct CodeCoverageCommands: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "coverage",
        abstract: "Coverage tools",
        discussion: "",
        subcommands: [
            SwiftCodeCoverage.self
        ]
    )
}

private struct SwiftCodeCoverageOptions: ParsableArguments {
    @Option(
        help: """
        The current directory.
        default is current directory `.`
        """,
        completion: .directory,
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var currentDirectory: AbsolutePath = .currentWorkingDirectory

    @Option(
        help: """
        The derived data directory name.
        default is `.build`
        """,
        completion: .directory
    )
    var derivedData: String = ".build"

    @Option(
        help: """
        The ignore filename regex to exclude files to not add for coverage.
        default is `\\.build|Tests`
        """
    )
    var ignoreFilenameRegex: String = CodeCoverage.Constants.ignoreFilenameRegex // "\.build|Tests"

    @Option(
        help: """
        The formatter option to print correctly the value.
        default is `Test Coverage: %.2f%%`
        """
    )
    var outputFormatter: String = CodeCoverage.Constants.outputFormat // "Test Coverage: %.2f%%"

    @Option(
        help: """
        The type of the service used to get the code coverage value.
        Possible value are (llvm-cov, codecov), default is codecov,
        """
    )
    var type: CodeCoverageFactory.CodeCoverageSwiftType = .codecov
}

private struct SwiftCodeCoverage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "swift",
        abstract: "Code coverage for Swift Package Manager tests.",
        discussion: ""
    )

    @OptionGroup
    var options: SwiftCodeCoverageOptions

    @Flag(
        help: """
        See some additional information
        """
    )
    var verbose: Bool = false

    func run() async throws {
        let log = ReportLog(component: "coverage", verbose: verbose)
        do {
            try await CodeCoverageFactory.run(
                currentDirectory: options.currentDirectory,
                ignoreFilenameRegex: options.ignoreFilenameRegex,
                outputFormat: options.outputFormatter,
                derivedData: options.derivedData,
                codeCoverageType: options.type,
                progress: log.progress
            )
            log.progress("Coverage complete")
        } catch {
            throw log.failure()
        }
    }
}

extension CodeCoverageFactory.CodeCoverageSwiftType: ExpressibleByArgument {}
