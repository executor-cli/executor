import ExecutorCore
import Foundation

struct CodeCoverageLLVMCov: CodeCoverageService {
    /// "/Users/amine/Developer/workspace/executor/.build/arm64-apple-macosx/debug/executorPackageTests.xctest/Contents/MacOS/executorPackageTests",
    private let executorPackageTests: AbsolutePath
    /// Further test binaries (one per test target with the swiftbuild build system), passed as `-object`.
    private let objects: [AbsolutePath]
    private let instrProfile: AbsolutePath
    // "/Users/amine/Developer/workspace/executor/.build/arm64-apple-macosx/debug/executorPackageTests.xctest/Contents/MacOS/executorPackageTests
    // -instr-profile=/Users/amine/Developer/workspace/executor/.build/arm64-apple-macosx/debug/codecov/default.profdata"
    private let ignoreFilenameRegex: String
    private let commandRunnerService: any CommandRunnerService

    init(
        executorPackageTests: AbsolutePath,
        objects: [AbsolutePath] = [],
        instrProfile: AbsolutePath,
        ignoreFilenameRegex: String = CodeCoverage.Constants.ignoreFilenameRegex,
        commandRunnerService: any CommandRunnerService
    ) {
        self.executorPackageTests = executorPackageTests
        self.objects = objects
        self.instrProfile = instrProfile
        self.ignoreFilenameRegex = ignoreFilenameRegex
        self.commandRunnerService = commandRunnerService
    }

    func run() async throws -> Double {
        let result = try await commandRunnerService.export(
            executorPackageTests: executorPackageTests,
            objects: objects,
            instrProfile: instrProfile,
            ignoreFilenameRegex: ignoreFilenameRegex
        )

        guard !result.data.isEmpty else { return 0.0 }
        guard let firstData = result.data.first else { return 0.0 }

        return firstData.totals.lines.percent.roundToDecimal()
    }
}
