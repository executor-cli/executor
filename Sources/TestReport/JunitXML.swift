import Foundation
import XCResultKit

/// XML Serializable object
public protocol XmlSerializable: Sendable {
    /// The xml string result
    var xmlString: String { get }
}

#if !os(Linux)
private enum Constants {
    static let screenshotFolder: String = "screenshotRoot"
    static let numFormatter: NumberFormatter = {
        let numFormatter = NumberFormatter()
        numFormatter.maximumFractionDigits = 3
        numFormatter.locale = Locale(identifier: "en_US")
        return numFormatter
    }()
}

/// Creation of the Junit xml
public struct JunitXML: XmlSerializable, @unchecked Sendable {
    struct TestrunProperty: Sendable {
        let name: String
        let value: String

        var xmlNode: XMLElement {
            let prop = XMLElement(name: "property")
            prop.addAttribute(name: name, stringValue: value)
            return prop
        }
    }

    // MARK: - Properties

    private let resultFile: XCResultFile
    private let projectRoot: String
    private let invocationRecord: ActionsInvocationRecord
    private let testReportFormat: TestReportFormat = .junit
    private let screenshotRoot: String

    /// Create a new JunitXML
    /// - Parameters:
    ///   - url: The url location of  the `xcresult` file
    ///   - projectRoot: The Project directory to create a link
    ///   - screenshotRoot: The screenshot root URL to save the attachments files
    public init?(
        with url: URL,
        projectRoot: String = "",
        screenshotRoot: String? = nil
    ) {
        self.resultFile = XCResultFile(url: url)
        self.screenshotRoot = screenshotRoot
            .mapOptional(defaultValue: projectRoot) { $0.appending("/\(Constants.screenshotFolder)") }
        guard let record = resultFile.getInvocationRecord() else {
            return nil
        }

        self.projectRoot = projectRoot
        self.invocationRecord = record
    }

    // MARK: XmlSerializable

    public var xmlString: String {
        let testsuites = createRootElement()
        let xml = XMLDocument(rootElement: testsuites)
        xml.characterEncoding = "UTF-8"

        let metrics = invocationRecord.metrics
        let testsCount = metrics.testsCount ?? 0
        testsuites.addAttribute(name: "tests", stringValue: String(testsCount))
        let testsFailedCount = metrics.testsFailedCount ?? 0
        testsuites.addAttribute(name: "failures", stringValue: String(testsFailedCount))
        testsuites.addAttribute(name: "errors", stringValue: "0") // apparently Jenkins needs this?!

        let testActions = invocationRecord.actions.filter { $0.schemeCommandName == "Test" }
        guard !testActions.isEmpty else {
            return xml.xmlString(options: [.nodePrettyPrint, .nodeCompactEmptyElement])
        }

        var overallTestSuiteDuration = 0.0
        for testAction in testActions {
            guard let testsId = testAction.actionResult.testsRef?.id,
                  let testPlanRun = resultFile.getTestPlanRunSummaries(id: testsId) else {
                continue
            }

            let testPlanRunSummaries = testPlanRun.summaries
            let failureSummaries = invocationRecord.issues.testFailureSummaries

            let startDate = testAction.startedTime
            let endDate = testAction.endedTime
            let duration = endDate.timeIntervalSince(startDate)
            overallTestSuiteDuration += duration

            for thisSummary in testPlanRunSummaries {
                for thisTestableSummary in thisSummary.testableSummaries {
                    for group in thisTestableSummary.tests {
                        for testsuite in createTestSuite(
                            group,
                            failureSummaries: failureSummaries,
                            testAction: testAction
                        ) {
                            testsuites.addChild(testsuite)
                        }
                    }
                }
            }
        }

        testsuites.addAttribute(
            name: "time", stringValue: Constants.numFormatter.unwrappedString(for: overallTestSuiteDuration)
        )

        return xml.xmlString(options: [.nodePrettyPrint, .nodeCompactEmptyElement])
    }

    // MARK: Private methods

    private func createRootElement() -> XMLElement {
        XMLElement(name: NodeNames.junit.testsuitesName)
    }

    /// The XMLElement produced by this function is not allowed in the junit XML format and thus unused.
    /// It is kept in case it serves another format.
    private func runDestinationXML(_ destination: ActionRunDestinationRecord) -> XMLElement {
        let properties = XMLElement(name: "properties")
        if !destination.displayName.isEmpty {
            properties.addChild(
                TestrunProperty(
                    name: "destination",
                    value: destination.displayName
                ).xmlNode
            )
        }
        if !destination.targetArchitecture.isEmpty {
            properties.addChild(
                TestrunProperty(
                    name: "architecture",
                    value: destination.targetArchitecture
                ).xmlNode
            )
        }
        let record = destination.targetSDKRecord
        if !record.name.isEmpty {
            properties.addChild(
                TestrunProperty(
                    name: "sdk",
                    value: record.name
                ).xmlNode
            )
        }
        return properties
    }

    private func createTestSuite(
        _ group: ActionTestSummaryGroup,
        failureSummaries: [TestFailureIssueSummary],
        testDirectory: String = "",
        testAction: ActionRecord
    ) -> [XMLElement] {
        guard group.identifierString.hasSuffix(".xctest") || group.subtestGroups.isEmpty else {
            return group.subtestGroups.reduce([XMLElement]()) { rslt, subGroup in
                rslt + createTestSuite(
                    subGroup,
                    failureSummaries: failureSummaries,
                    testDirectory: subGroup.identifierString,
                    testAction: testAction
                )
            }
        }

        if group.subtestGroups.isEmpty {
            return [
                createTestSuiteFinally(
                    group,
                    tests: group.subtests,
                    failureSummaries: failureSummaries,
                    testDirectory: testDirectory
                )
            ]
        } else {
            let combined = group.subtestGroups.reduce([XMLElement]()) {
                rslt,
                    subGroup in
                rslt + createTestCases(
                    for: subGroup.nameString,
                    tests: subGroup.subtests,
                    failureSummaries: failureSummaries
                )
            }
            let node = group.testSuiteXML(numFormatter: Constants.numFormatter)
            combined.forEach { node.addChild($0) }
            return [node]
        }
    }

    private func createTestSuiteFinally(
        _ group: ActionTestSummaryGroup,
        tests: [ActionTestMetadata],
        failureSummaries: [TestFailureIssueSummary],
        testDirectory: String = ""
    ) -> XMLElement {
        let node = group.testSuiteXML(numFormatter: Constants.numFormatter)

        for thisTest in tests {
            let testcase = thisTest.xmlNode(
                classname: group.nameString,
                numFormatter: Constants.numFormatter,
                format: testReportFormat
            )
            if thisTest.isFailed {
                if let summary = thisTest.failureSummary(in: failureSummaries) {
                    testcase.addChild(summary.failureXML(projectRoot: projectRoot))
                } else {
                    testcase.addChild(failureWithoutSummary)
                }
                testcase.addAttachment(
                    for: thisTest,
                    result: resultFile,
                    destination: screenshotRoot
                )
            }
            node.addChild(testcase)
        }
        return node
    }

    private func createTestCases(
        for name: String, tests: [ActionTestMetadata], failureSummaries: [TestFailureIssueSummary]
    ) -> [XMLElement] {
        var combined = [XMLElement]()
        for thisTest in tests {
            let testcase = thisTest.xmlNode(
                classname: name,
                numFormatter: Constants.numFormatter,
                format: testReportFormat
            )
            if thisTest.isFailed {
                if let summary = thisTest.failureSummary(in: failureSummaries) {
                    testcase.addChild(summary.failureXML(projectRoot: projectRoot))
                } else {
                    testcase.addChild(failureWithoutSummary)
                }
                testcase.addAttachment(
                    for: thisTest,
                    result: resultFile,
                    destination: screenshotRoot
                )
            } else if thisTest.isSkipped {
                testcase.addChild(skippedWithoutSummary)
            }
            combined.append(testcase)
        }
        return combined
    }

    private var failureWithoutSummary: XMLElement {
        XMLElement(name: "failure")
    }

    private var skippedWithoutSummary: XMLElement {
        XMLElement(name: "skipped")
    }
}

extension XMLElement {
    fileprivate func addAttribute(name: String, stringValue: String) {
        if let attr = XMLNode.attribute(withName: name, stringValue: stringValue) as? XMLNode {
            addAttribute(attr)
        }
    }

    fileprivate func addAttachment(
        for testMetaData: ActionTestMetadata,
        result: XCResultFile,
        destination: String
    ) {
        let attachments = testMetaData.printSummaryRef(result: result)
            .flatMap { $0.attachments }
        if !attachments.isEmpty {
            let node = XMLElement(name: NodeNames.junit.testcaseSystemOut)
            var stringValues: [String] = []
            URL(fileURLWithPath: destination).createDirectoryIfNecessary(createIntermediates: true)
            for attachment in attachments {
                guard let filename = attachment.filename else { continue }

                // Extract the attachment to created inside `destination` path
                result.exportAttachment(attachment: attachment, outputPath: destination)
                stringValues.append("[[ATTACHMENT|\(Constants.screenshotFolder.appending("/\(filename)"))]]")
            }
            node.stringValue = stringValues.joined(separator: "\n")
            addChild(node)
        }
    }
}

extension ActionTestMetadata {
    fileprivate func xmlNode(
        classname: String,
        numFormatter: NumberFormatter,
        format: TestReportFormat
    ) -> XMLElement {
        let testcase = XMLElement(name: NodeNames.junit.testcaseName)
        testcase.addAttribute(name: "name", stringValue: name ?? "No-name")
        if let time = duration, !NodeNames.junit.testcaseDurationName.isEmpty {
            let correctedTime = numFormatter.unwrappedString(for: time)
            testcase.addAttribute(
                name: NodeNames.junit.testcaseDurationName,
                stringValue: correctedTime
            )
            if !NodeNames.junit.testcaseClassNameName.isEmpty {
                testcase.addAttribute(name: NodeNames.junit.testcaseClassNameName, stringValue: classname)
            }
        }
        return testcase
    }

    fileprivate func printSummaryRef(result: XCResultFile) -> [ActionTestActivitySummary] {
        guard let id = summaryRef?.id,
              let tests = result.getActionTestSummary(id: id) else { return [ActionTestActivitySummary]() }

        return tests.activitySummaries.compactMap {
            printActionTestActivitySummary(from: $0)
        }
    }

    private func printActionTestActivitySummary(
        from summary: ActionTestActivitySummary
    ) -> ActionTestActivitySummary? {
        if summary.activityType == "com.apple.dt.xctest.activity-type.internal",
           !summary.attachments.isEmpty {
            return summary
        } else {
            if summary.subactivities.isEmpty {
                return nil
            } else {
                var subactivitieResult: ActionTestActivitySummary?
                for subactivitie in summary.subactivities {
                    subactivitieResult = printActionTestActivitySummary(from: subactivitie)
                }
                return subactivitieResult
            }
        }
    }
}

extension ActionTestSummaryGroup {
    fileprivate struct TestMetrics: Sendable {
        let tests: Int
        let failures: Int
    }

    fileprivate var identifierString: String {
        identifier ?? ""
    }

    fileprivate func testSuiteXML(numFormatter: NumberFormatter) -> XMLElement {
        let testsuite = XMLElement(name: "testsuite")
        testsuite.addAttribute(name: "name", stringValue: nameString)
        let stats = statistics
        testsuite.addAttribute(name: "tests", stringValue: String(stats.tests))
        testsuite.addAttribute(name: "failures", stringValue: String(stats.failures))
        testsuite.addAttribute(name: "errors", stringValue: "0") // apparently Jenkins needs this?!
        testsuite.addAttribute(name: "time", stringValue: numFormatter.unwrappedString(for: duration))
        return testsuite
    }

    private func sonarFileXML(projectRoot: String) -> XMLElement {
        let testsuite = XMLElement(name: "file")
        testsuite.addAttribute(name: "path", stringValue: relativeFilenameGuess(in: projectRoot))
        return testsuite
    }

    private func relativeFilenameGuess(in projectRoot: String) -> String {
        guard !projectRoot.isEmpty else {
            return identifierString
        }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: projectRoot, isDirectory: &isDirectory),
              isDirectory.boolValue == true else {
            return identifierString
        }

        let url = URL(fileURLWithPath: projectRoot)
        let arguments = ["-rl", "--include", "*.swift", "class \(identifierString)[ |:]", "."]
        do {
            let filelistData = try Shell.execute(program: "/usr/bin/grep", with: arguments, at: url)
            guard let result = String(
                decoding: filelistData,
                as: UTF8.self
            ).components(separatedBy: "\n").first, !result.isEmpty else {
                return identifierString
            }

            if result.hasPrefix("./") {
                return String(result.dropFirst(2))
            }
            return result
        } catch {
            return identifierString
        }
    }

    private var statistics: TestMetrics {
        TestMetrics(tests: numberOfTests, failures: numberOfFailures)
    }

    private var numberOfTests: Int {
        subtests.count + subtestGroups.reduce(0) { result, group in
            result + group.numberOfTests
        }
    }

    private var numberOfFailures: Int {
        let num = subtestGroups.reduce(0) { result, group in
            result + group.numberOfFailures
        }
        return num + subtests.reduce(0) { result, test in
            result + test.isFailed.intValue
        }
    }
}

extension TestFailureIssueSummary {
    fileprivate func failureXML(projectRoot: String = "") -> XMLElement {
        let failure = XMLElement(name: "failure")
        var value = message
        if let loc = documentLocationInCreatingWorkspace?.url {
            if let url = URL(string: loc) {
                let relative = relativePart(of: url, relativeTo: projectRoot)
                if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
                   let line = comps.fragment?.components(separatedBy: "&").first(
                       where: { $0.starts(with: "StartingLineNumber") }
                   ),
                   let num = line.components(separatedBy: "=").last {
                    value += " (\(relative):\(num))"
                } else {
                    value += " (\(loc))"
                }
            } else {
                value += " (\(loc))"
            }
        }
        if !value.isEmpty {
            // failure.addAttribute(name: "name", stringValue: value)
            let textNode = XMLNode(kind: .text)
            textNode.objectValue = value
            failure.addChild(textNode)
            failure.addAttribute(name: "message", stringValue: "short")
        }
        return failure
    }

    private func relativePart(of url: URL, relativeTo projectRoot: String) -> String {
        guard !projectRoot.isEmpty else {
            return url.path
        }

        let parts = url.path.components(separatedBy: "/\(projectRoot)")
        guard parts.count > 1 else {
            return url.path
        }

        let relative = parts[parts.count - 1]
        return relative.starts(with: "/") ?
            String(relative.dropFirst()) :
            relative
    }
}

extension Bool {
    fileprivate var intValue: Int {
        self ? 1 : 0
    }
}

extension ActionTestMetadata {
    fileprivate func failureSummary(in summaries: [TestFailureIssueSummary]) -> TestFailureIssueSummary? {
        summaries.first { summary in
            summary.testCaseName == identifier?.replacingOccurrences(of: "/", with: ".") ||
                summary.testCaseName == "-[\(identifier?.replacingOccurrences(of: "/", with: " ") ?? "")]"
        }
    }
}

extension NumberFormatter {
    fileprivate func unwrappedString(for input: Double?) -> String {
        string(for: input) ?? ""
    }
}

extension ActionTestSummaryGroup {
    fileprivate var nameString: String {
        name ?? "Unnamed"
    }
}

extension ActionTestMetadata {
    fileprivate var isFailed: Bool {
        isSuccessful == false && isSkipped == false
    }

    private var isSuccessful: Bool {
        testStatus == "Success" || testStatus == "Expected Failure"
    }

    fileprivate var isSkipped: Bool {
        testStatus == "Skipped"
    }
}

private enum Shell {
    static func execute(
        program: String,
        with arguments: [String],
        at executionPath: URL? = nil
    ) throws -> Data {
        let task = Process()
        if let directoryUrl = executionPath {
            task.currentDirectoryURL = directoryUrl
        }
        task.executableURL = URL(fileURLWithPath: program)
        task.arguments = arguments
        let errorPipe = Pipe()
        task.standardError = errorPipe
        let outPipe = Pipe()
        task.standardOutput = outPipe
        try task.run()
        let fileHandle = outPipe.fileHandleForReading
        let data = fileHandle.readDataToEndOfFile()
        task.waitUntilExit()
        let status = task.terminationStatus
        if status != 0 {
            let fileHandle = errorPipe.fileHandleForReading
            let data = fileHandle.readDataToEndOfFile()
            let errorMessage = String(decoding: data, as: UTF8.self)
            throw CLIError.executionError(code: Int(status), message: errorMessage)
        } else {
            return data
        }
    }

    enum CLIError: Error {
        case executionError(code: Int, message: String)
    }
}

extension Foundation.URL {
    fileprivate func createDirectoryIfNecessary(createIntermediates: Bool = false) {
        var isDirectory: ObjCBool = false
        if !FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) {
            try? FileManager.default.createDirectory(
                at: self,
                withIntermediateDirectories: createIntermediates
            )
        }
    }
}

private struct NodeNames: Sendable {
    let testsuitesName: String
    let testcaseName: String
    let testcaseDurationName: String
    let testcaseClassNameName: String
    let testcaseSystemOut: String

    static let junit = NodeNames(
        testsuitesName: "testsuites",
        testcaseName: "testcase",
        testcaseDurationName: "time",
        testcaseClassNameName: "classname",
        testcaseSystemOut: "system-out"
    )
}

extension Optional {
    func mapOptional<Value>(defaultValue value: Wrapped, callback: (Wrapped) -> Value) -> Value {
        callback(self ?? value)
    }
}
#endif
