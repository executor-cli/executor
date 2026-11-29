import ArgumentParser
import Files
import Foundation
import TestReport

extension TestReportFormat: ExpressibleByArgument {}
extension TestReportType: ExpressibleByArgument {}

enum ParseError: Error {
    case argumentError
    case cantUseOnLinux
}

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

    func run() async throws {
        switch (format, reportForType) {
        case (.junit, .xcode):
            let xcresults = try reportPath.extractDerivedDataPath()
            guard !xcresults.isEmpty else {
                throw ParseError.argumentError
            }

            for (offset, xcresult) in xcresults.enumerated() {
                try outputJUnitXML(
                    for: xcresult,
                    fileName: name.createFileName(
                        position: offset
                    )
                )
            }
        case (.junit, .swift):
            // log.log is what `executor swift test` writes; other .log files (app.log, ...) hold no results.
            let swiftTestLog = URL(fileURLWithPath: reportPath).appending(path: "log.log").path
            try outputJUnitXMLSwift(
                for: FileManager.default.fileExists(atPath: swiftTestLog) ? swiftTestLog : reportPath
                    .extractLogPath(),
                fileName: name
            )
        }
    }

    private func outputJUnitXML(
        for xcresult: String,
        fileName: String
    ) throws {
#if os(Linux)
        throw ParseError.cantUseOnLinux
#else

        guard let junitXML = JunitXML(
            with: URL(fileURLWithPath: xcresult),
            projectRoot: projectRoot,
            screenshotRoot: screenshotPath
        ) else {
            throw ParseError.argumentError
        }

        try writeTo(folder: outputPath, filename: fileName, stdOut: junitXML)
#endif
    }

    private func outputJUnitXMLSwift(
        for log: String,
        fileName: String
    ) throws {
        let contentLog = try Files.File(path: log).readAsString(encodedAs: .utf8)
        let junitXML = try JunitXMLSwift(input: contentLog)
        try writeTo(folder: outputPath, filename: fileName, stdOut: junitXML)
    }

    private func writeTo(folder: String, filename: String, stdOut: XmlSerializable) throws {
        try Folder(path: folder)
            .createFile(
                at: filename,
                contents: Data("\(stdOut.xmlString)\n".utf8)
            )
    }
}
