import Foundation

/// Converts test artifacts to JUnit data, leaving input discovery and output locations to the caller.
package struct JUnitReportGenerator {
    private let progress: (StaticString) -> Void

    package init(progress: @escaping (StaticString) -> Void) {
        self.progress = progress
    }

    package func swift(log: String) throws -> Data {
        progress("Reading Swift test log")
        let contents = try String(contentsOfFile: log, encoding: .utf8)
        progress("Generating Swift JUnit report")
        let report = try JunitXMLSwift(input: contents)
        return Data("\(report.xmlString)\n".utf8)
    }

#if !os(Linux)
    package func xcode(result: URL, projectRoot: String, screenshotRoot: String?) throws -> Data {
        progress("Reading Xcode test results")
        guard let report = JunitXML(with: result, projectRoot: projectRoot, screenshotRoot: screenshotRoot)
        else {
            throw ReportError.invalidResult
        }

        progress("Generating Xcode JUnit report")
        return Data("\(report.xmlString)\n".utf8)
    }

    private enum ReportError: Error {
        case invalidResult
    }
#endif
}
