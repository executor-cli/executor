import XCTest
@testable import DestinationDevices

final class PlatformTests: XCTestCase {
    var destinationSimulator: DestinationSimulatorMock!

    override func setUpWithError() throws {
        try super.setUpWithError()
        destinationSimulator = DestinationSimulatorMock()
    }

    override func tearDownWithError() throws {
        try super.tearDownWithError()
        destinationSimulator = nil
    }

    // MARK: - simulator property

    func test_simulator_returns_iPhone_for_iOS() {
        XCTAssertEqual(Platform.iOS.simulator, .iPhone)
    }

    func test_simulator_returns_iPad_for_iPadOS() {
        XCTAssertEqual(Platform.iPadOS.simulator, .iPad)
    }

    func test_simulator_returns_appleWatch_for_watchOS() {
        XCTAssertEqual(Platform.watchOS.simulator, .appleWatch)
    }

    func test_simulator_returns_appleTv_for_tvOS() {
        XCTAssertEqual(Platform.tvOS.simulator, .appleTv)
    }

    func test_simulator_returns_macOS_for_macOS() {
        XCTAssertEqual(Platform.macOS.simulator, .macOS)
    }

    // MARK: - description property

    func test_description_returns_rawValue() {
        XCTAssertEqual(Platform.iOS.description, "iOS")
        XCTAssertEqual(Platform.iPadOS.description, "iPadOS")
        XCTAssertEqual(Platform.watchOS.description, "watchOS")
        XCTAssertEqual(Platform.tvOS.description, "tvOS")
        XCTAssertEqual(Platform.macOS.description, "macOS")
    }

    // MARK: - sdk property

    func test_sdk_returns_iphonesimulator_for_iOS() {
        XCTAssertEqual(Platform.iOS.sdk, "iphonesimulator")
    }

    func test_sdk_returns_iphonesimulator_for_iPadOS() {
        XCTAssertEqual(Platform.iPadOS.sdk, "iphonesimulator")
    }

    func test_sdk_returns_iphonesimulator_for_tvOS() {
        XCTAssertEqual(Platform.tvOS.sdk, "iphonesimulator")
    }

    func test_sdk_returns_iphonesimulator_for_watchOS() {
        XCTAssertEqual(Platform.watchOS.sdk, "iphonesimulator")
    }

    func test_sdk_returns_macosx_for_macOS() {
        XCTAssertEqual(Platform.macOS.sdk, "macosx")
    }

    // MARK: - extensionName property

    func test_extensionName_returns_ipa_for_iOS() {
        XCTAssertEqual(Platform.iOS.extensionName, ["ipa"])
    }

    func test_extensionName_returns_ipa_for_iPadOS() {
        XCTAssertEqual(Platform.iPadOS.extensionName, ["ipa"])
    }

    func test_extensionName_returns_ipa_for_tvOS() {
        XCTAssertEqual(Platform.tvOS.extensionName, ["ipa"])
    }

    func test_extensionName_returns_ipa_for_watchOS() {
        XCTAssertEqual(Platform.watchOS.extensionName, ["ipa"])
    }

    func test_extensionName_returns_pkg_and_app_for_macOS() {
        XCTAssertEqual(Platform.macOS.extensionName, ["pkg", "app"])
    }
}
