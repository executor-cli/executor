#if !os(Linux)
import Foundation
import XCTest
@testable import TestReport

final class TestReportTests: XCTestCase {
    lazy var temporaryOutputDirectoryURL: URL = {
        // Setup a temp test folder that can be used as a sandbox
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let temporaryOutputDirectoryName = ProcessInfo().globallyUniqueString
        return tempDirectoryURL.appendingPathComponent(temporaryOutputDirectoryName)
    }()

    func test_generate_junit_content() {
        // GIVEN
        guard let path = Bundle.module.url(
            forResource: "Test-AppUnderTests",
            withExtension: "xcresult"
        ) else {
            XCTFail("Missing file: Test-AppUnderTests")
            return
        }

        // WHEN
        let junitXML = JunitXML(
            with: path,
            projectRoot: ""
        )

        // THEN
        let expectedJunitXMLString = expectedJunitXMLResult()
        XCTAssert(junitXML?.xmlString == expectedJunitXMLString)
    }

    func test_generate_failed_result_junit_content() {
        // GIVEN
        guard let path = Bundle.module.url(
            forResource: "Test-AppUnderTests-failed-test",
            withExtension: "xcresult"
        ) else {
            XCTFail("Missing file: Test-AppUnderTests-failed-test")
            return
        }

        let temporaryOutput = temporaryOutputDirectoryURL.path

        // WHEN
        let junitXML = JunitXML(
            with: path,
            projectRoot: ".",
            screenshotRoot: temporaryOutput
        )

        // THEN
        let expectedJunitXMLString = expectedJunitXMLResultWithFailedTest()
        XCTAssert(junitXML?.xmlString == expectedJunitXMLString)
    }

    private func expectedJunitXMLResult() -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <testsuites tests="2" failures="0" errors="0" time="88.38">
            <testsuite name="AppUnderTestsUITests.xctest" tests="2" failures="0" errors="0" time="13.926">
                <testcase name="testAssert()" time="7.083" classname="DebugAppUnderTests"/>
                <testcase name="testFailedAssert()" time="6.839" classname="DebugAppUnderTests"/>
            </testsuite>
        </testsuites>
        """
    }

    private func expectedJunitXMLResultWithFailedTest() -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <testsuites tests="2" failures="1" errors="0" time="48.34">
            <testsuite name="AppUnderTestsUITests.xctest" tests="2" failures="1" errors="0" time="15.263">
                <testcase name="testAssert()" time="7.872" classname="DebugAppUnderTests"/>
                <testcase name="testFailedAssert()" time="7.387" classname="DebugAppUnderTests">
                    <failure message="short">failed: caught error: "invalidAssertForPage(message: "given page: AppUnderTestsAfActions.ContentView.Page is not equal to expected page: AppUnderTestsAfActions.DetailView.Page")" (/Users/abensalah/Developer/workspaces/automation_farm/Sources/AutomationFarm/iOS/DebugRobot.swift:131)</failure>
                    <system-out>[[ATTACHMENT|screenshotRoot/kXCTAttachmentScreenRecording_1_D2E3E4EB-F385-4F0A-ACD2-ADD61815015C.mp4]]</system-out>
                </testcase>
            </testsuite>
        </testsuites>
        """
    }
}

private struct Resource {
    let name: String
    let type: String
    let url: URL

    init(name: String, type: String, sourceFile: StaticString = #file) throws {
        self.name = name
        self.type = type

        let testCaseURL = URL(fileURLWithPath: "\(sourceFile)", isDirectory: false)
        let testsFolderURL = testCaseURL.deletingLastPathComponent()
        let resourcesFolderURL = testsFolderURL.deletingLastPathComponent()
            .appendingPathComponent("Resources", isDirectory: true)
        self.url = resourcesFolderURL.appendingPathComponent("\(name).\(type)", isDirectory: false)
    }
}
#endif
