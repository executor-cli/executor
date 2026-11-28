#if os(macOS)
import ExecutorCore
import Foundation
import XCTest
@testable import CodeCoverage

final class CodeCoverageXcodeTests: XCTestCase {
    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the
        // class.
    }

    func test_extract_code_coverage_from_xcresult() async throws {
        // GIVEN
        let projectPath = "/Users/amine/Developer/workspace/pass-application"

        guard let currentDirectory = AbsolutePath(argument: projectPath) else {
            XCTFail("Can't create currentDirectory AbsolutePath")
            return
        }
        guard let path = Bundle.module.url(
            forResource: "xcode_summary",
            withExtension: "xcresult"
        ) else {
            XCTFail("Missing file: xcode_summary.xcresult")
            return
        }
        guard let xcresultFile = AbsolutePath(argument: path.relativePath) else {
            XCTFail("Can't create xcresultFile AbsolutePath")
            return
        }

        // WHEN

        let underTest = CodeCoverageXcode(
            currentDirectory: currentDirectory,
            xcresultFile: xcresultFile,
            commandRunnerService: CommandRunnerServiceFactory.make(verbose: false)
        )

        let result = try await underTest.run()

        // THEN
        XCTAssertEqual(result, Double(36.62))
    }
}
#endif
