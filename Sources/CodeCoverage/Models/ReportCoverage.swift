import ExecutorCore
import Foundation

/// Represents code coverage data for a single file.
public struct ReportFile {
    /// The name of the file.
    public let fileName: String
    /// The coverage percentage for the file.
    public let coverage: Float
}

/// Represents a section of code coverage data.
public struct ReportSection {
    /// The title of the section.
    public let title: String
    /// The coverage data for files in this section.
    public let items: [ReportFile]
}

/// Represents a complete code coverage report.
public struct Report {
    /// The sections that make up the report.
    public let sections: [ReportSection]
}

extension ReportSection {
    init(fromSPM spm: SPMCoverage, currentDirectory: AbsolutePath) {
        self.title = "Swift Package Manager"
        self.items = spm.data.flatMap {
            $0.files.map {
                ReportFile(
                    fileName: $0.filename.deletingPrefix(currentDirectory.pathString + "/"),
                    coverage: $0.summary.percent
                )
            }
        }
    }

    init(fromTarget target: Target, currentDirectory: AbsolutePath) {
        self.title = ""
        self.items = target.files.map {
            ReportFile(
                fileName: $0.name.deletingPrefix(currentDirectory.pathString + "/"),
                coverage: $0.percentageCoverage
            )
        }
    }
}

extension String {
    fileprivate func deletingPrefix(_ prefix: String) -> String {
        guard hasPrefix(prefix) else { return self }

        return String(dropFirst(prefix.count))
    }
}
