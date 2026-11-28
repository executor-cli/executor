import Foundation

/// Protocol for formatting code coverage reports.
public protocol ReportFormater {
    /// Generates a formatted report for the entire coverage data.
    /// - Parameters:
    ///   - report: The coverage report to format.
    ///   - minimumCoverage: The minimum coverage threshold.
    /// - Returns: A formatted string representation of the report.
    func report(_ report: Report, minimumCoverage: Float) -> String
    /// Generates a formatted report for a specific section.
    /// - Parameters:
    ///   - reportSection: The report section to format.
    ///   - minimumCoverage: The minimum coverage threshold.
    /// - Returns: A formatted string representation of the section.
    func report(_ reportSection: ReportSection, minimumCoverage: Float) -> String
    /// Generates a formatted report for a specific file.
    /// - Parameters:
    ///   - reportFile: The report file to format.
    ///   - minimumCoverage: The minimum coverage threshold.
    /// - Returns: A formatted string representation of the file.
    func report(_ reportFile: ReportFile, minimumCoverage: Float) -> String
}

struct ReportFormaterMarkdown: ReportFormater {
    func report(_ report: Report, minimumCoverage: Float) -> String {
        report.sections.reduce("") { result, section in
            result + self.report(section, minimumCoverage: minimumCoverage) + "\n"
        }
    }

    func report(_ reportSection: ReportSection, minimumCoverage: Float) -> String {
        var markdown = "## \(reportSection.title)\n"

        markdown += """
        | File | Coverage ||
        | --- | --- | --- |\n
        """

        markdown += reportSection.items.map {
            report($0, minimumCoverage: minimumCoverage) + "\n"
        }.joined()

        return markdown
    }

    func report(_ reportFile: ReportFile, minimumCoverage: Float) -> String {
        "\(reportFile.fileName) | \(reportFile.coverage)% | \(reportFile.coverage > minimumCoverage ? "✅" : "⚠️")"
    }
}
