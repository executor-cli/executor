import Foundation

/// Code coverage related constants and utilities.
public enum CodeCoverage {
    /// Constants used for code coverage operations.
    public enum Constants {
        /// Regular expression pattern for filenames to ignore during coverage calculation.
        public static let ignoreFilenameRegex = "\\.build|Tests"
        /// Format string for coverage output display.
        public static let outputFormat = "Test Coverage: %.2f%%"
    }
}

public enum CodeCoverageError: Error {
    case notFoundXCTest
    case notFoundProfData
    case notFoundCodeCovJson
}

/// Protocol for code coverage service implementations.
public protocol CodeCoverageService {
    /// Runs the code coverage analysis.
    /// - Returns: The coverage percentage as a `Double`.
    /// - Throws: An error if the coverage analysis fails.
    func run() async throws -> Double
}

/// Protocol for formatting code coverage output.
public protocol CodeCoverageOutputFormat {
    /// Formats and outputs the coverage percentage.
    /// - Parameter percentage: The coverage percentage to format.
    func format(_ percentage: Double)
}

struct CodeCoverageOutputFormatDefault: CodeCoverageOutputFormat {
    private let outputFormat: String

    init(outputFormat: String) {
        self.outputFormat = outputFormat
    }

    func format(_ percentage: Double) {
        let value = String(format: outputFormat, percentage)
        print(value)
    }
}
