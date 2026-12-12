import ExecutorCore
import Foundation

struct CodeCoverageCodecov: CodeCoverageService {
    private let currentDirectory: AbsolutePath
    private let ignoreFilenameRegex: String
    private let codecovJsonPath: AbsolutePath
    private let coverageCalculator: any CoverageCalculator

    init(
        currentDirectory: AbsolutePath,
        codecovJsonPath: AbsolutePath,
        ignoreFilenameRegex: String,
        coverageCalculator: any CoverageCalculator
    ) {
        self.currentDirectory = currentDirectory
        self.ignoreFilenameRegex = ignoreFilenameRegex
        self.codecovJsonPath = codecovJsonPath
        self.coverageCalculator = coverageCalculator
    }

    func run() throws -> Double {
        let data = try Data(contentsOf: codecovJsonPath.path)
        let coverage = try JSONDecoder().decode(SPMCoverage.self, from: data)

        guard !coverage.data.isEmpty else { return 0.0 }
        guard let coverageFirst = coverage.data.first else { return 0.0 }

        let files = coverageFirst.filteringFiles(excludedFromSearchWithPattern: ignoreFilenameRegex).files

        return try coverageCalculator.calculate(files: files)
    }
}

protocol CoverageCalculator {
    func calculate(files: [SPMCoverageFile]) throws -> Double
}

struct CoverageCalculatorDefault: CoverageCalculator {
    func calculate(files: [SPMCoverageFile]) throws -> Double {
        let totalLines = files.reduce(0) { partialResult, coverageFile in
            partialResult + coverageFile.summary.count
        }

        let coverageLinesValue: Float = files
            .reduce(0.0) { partialResult, coverageFile in
                partialResult + (
                    (coverageFile.summary.percent * Float(coverageFile.summary.count)) / Float(totalLines)
                )
            }

        return Double(coverageLinesValue).roundToDecimal()
    }
}
