import ArgumentParser
import CommandLineKit
import Files
import Foundation
import TestReport

extension TestReportFormat: ExpressibleByArgument {}
extension TestReportType: ExpressibleByArgument {}

struct Reportings: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "report",
        abstract: "A reporting tool used to extract some useful data."
    )

    @Option(
        name: .shortAndLong,
        help: "Type of project can be xcode or swift"
    )
    var reportForType: TestReportType = .xcode

    @Argument(
        help: """
        The path folder for DerivedData to find the .xcresult file.
        (ex: ../ndi/xcodebuilds/DerivedData, the cli will search to find "Run-NDI-*.xcresult" inside the subfolder ./Logs/Test)
        """,
        completion: .directory
    )
    var reportPath: String

    @Option(
        name: .shortAndLong,
        help: """
            The output format. It can be 'junit'.
        """
    )
    var format: TestReportFormat = .junit

    @Option(
        name: .shortAndLong,
        help: """
        Path to the directory where the project folder is located
        """,
        completion: .directory
    )
    var projectRoot: String = "."

    @Option(
        name: .shortAndLong,
        help: """
        Path to the directory where the junit.xml file will be located
        """
    )
    var outputPath: String = "."

    @Option(
        name: .shortAndLong,
        help: """
        The name of file
        """
    )
    var name: String = "junit.xml"

    @Option(
        name: .shortAndLong,
        help: """
        The screenshot path, if it is empty the screenshot will be saved inside in project root path
        """
    )
    var screenshotPath: String?

    @Flag(help: "Show report generation steps on stderr.")
    var verbose = false

    func run() async throws {
        let log = ReportLog(component: "test-report", verbose: verbose)
        let generator = JUnitReportGenerator(progress: log.progress)
        do {
            switch (format, reportForType) {
            case (.junit, .xcode):
#if os(Linux)
                log.progress("Reading Xcode test results (requires macOS)")
                throw ExitCode.failure
#else
                log.progress("Finding Xcode test results")
                let xcresults = try reportPath.extractDerivedDataPath()
                for (offset, xcresult) in xcresults.enumerated() {
                    let data = try generator.xcode(
                        result: URL(fileURLWithPath: xcresult),
                        projectRoot: projectRoot,
                        screenshotRoot: screenshotPath
                    )
                    try write(data, filename: name.createFileName(position: offset), log: log)
                }
#endif
            case (.junit, .swift):
                log.progress("Finding Swift test log")
                let preferred = URL(fileURLWithPath: reportPath).appending(path: "log.log").path
                let path = try FileManager.default.fileExists(atPath: preferred) ? preferred : reportPath
                    .extractLogPath()
                let data = try generator.swift(log: path)
                try write(data, filename: name, log: log)
            }
            log.progress("Report complete")
        } catch {
            throw log.failure()
        }
    }

    private func write(_ data: Data, filename: String, log: ReportLog) throws {
        log.progress("Writing JUnit report")
        try Folder(path: outputPath).createFile(at: filename, contents: data)
    }
}
