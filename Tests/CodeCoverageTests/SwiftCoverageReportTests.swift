import Foundation
import XCTest
@testable import CodeCoverage

final class SwiftCoverageReportTests: XCTestCase {
    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the
        // class.
    }

    func test_decode_devices_list_tests_json_file() throws {
        // GIVEN
        guard let path = Bundle.module.url(
            forResource: "swift-coverage-report",
            withExtension: "json"
        ) else {
            XCTFail("Missing file: swift-coverage-report.json")
            return
        }

        let json = try Data(contentsOf: path)

        // WHEN

        let callable: (Data) throws -> SwiftCoverageReport = { data in
            try JSONDecoder()
                .decode(SwiftCoverageReport.self, from: data)
        }

        // THEN
        XCTAssertNoThrow(try callable(json))
    }
}
