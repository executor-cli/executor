import XCTest
@testable import DestinationDevices

final class DevicesTests: XCTestCase {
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
            forResource: "devices-list-tests",
            withExtension: "json"
        ) else {
            XCTFail("Missing file: devices-list-tests.json")
            return
        }

        let json = try Data(contentsOf: path)

        // WHEN

        let callable: (Data) throws -> Devices = { data in
            try JSONDecoder()
                .decode(Devices.self, from: data)
        }

        // THEN
        XCTAssertNoThrow(try callable(json))
    }
}
