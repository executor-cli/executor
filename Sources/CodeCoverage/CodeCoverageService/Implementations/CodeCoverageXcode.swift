import ExecutorCore
import Foundation

struct CodeCoverageXcode: CodeCoverageService {
    private let currentDirectory: AbsolutePath
    private let xcresultFile: AbsolutePath
    private let commandRunnerService: any CommandRunnerService
    private let ignoreFilenameRegex: String

    init(
        currentDirectory: AbsolutePath,
        xcresultFile: AbsolutePath,
        commandRunnerService: any CommandRunnerService,
        ignoreFilenameRegex: String = CodeCoverage.Constants.ignoreFilenameRegex
    ) {
        self.currentDirectory = currentDirectory
        self.xcresultFile = xcresultFile
        self.commandRunnerService = commandRunnerService
        self.ignoreFilenameRegex = ignoreFilenameRegex
    }

    func run() async throws -> Double {
        let coverage = try await commandRunnerService.xccov(xcresultFile)

        let targets = coverage.targets.map {
            ReportSection(
                fromTarget: $0.filteringFiles(pattern: ignoreFilenameRegex),
                currentDirectory: currentDirectory
            )
        }
        guard !targets.isEmpty else { return 0.0 }

        let items = targets.flatMap { $0.items }
        let coveragePercent = items.reduce(0.0) { result, reportFile in
            result + reportFile.coverage
        }

        let total = Double(coveragePercent) / Double(items.count)

        return total.roundToDecimal()
    }
}
