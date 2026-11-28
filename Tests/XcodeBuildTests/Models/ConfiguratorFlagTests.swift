import XCTest
@testable import XcodeBuild // Replace with the name of your module

class ConfiguratorFlagTests: XCTestCase {
    /// Test init with a true value
    func testInitWithTrue() {
        let flag = ConfiguratorFlag(true)
        XCTAssertEqual(flag, .enable, "ConfiguratorFlag should be .enable when initialized with true")
    }

    /// Test init with a false value
    func testInitWithFalse() {
        let flag = ConfiguratorFlag(false)
        XCTAssertEqual(flag, .disable, "ConfiguratorFlag should be .disable when initialized with false")
    }

    /// Test isEnabled property
    func testIsEnabled() {
        let enabledFlag = ConfiguratorFlag(true)
        XCTAssertTrue(enabledFlag.isEnabled, "isEnabled should return true for .enable flag")

        let disabledFlag = ConfiguratorFlag(false)
        XCTAssertFalse(disabledFlag.isEnabled, "isEnabled should return false for .disable flag")
    }

    /// Test isDisabled property
    func testIsDisabled() {
        let enabledFlag = ConfiguratorFlag(true)
        XCTAssertFalse(enabledFlag.isDisabled, "isDisabled should return false for .enable flag")

        let disabledFlag = ConfiguratorFlag(false)
        XCTAssertTrue(disabledFlag.isDisabled, "isDisabled should return true for .disable flag")
    }

    /// Test value property
    func testValue() {
        let enabledFlag = ConfiguratorFlag(true)
        XCTAssertEqual(enabledFlag.value, "YES", "value should be 'YES' for .enable flag")

        let disabledFlag = ConfiguratorFlag(false)
        XCTAssertEqual(disabledFlag.value, "NO", "value should be 'NO' for .disable flag")
    }

    /// Test Bool extension - configuratorFlag for true
    func testBoolExtensionTrue() {
        let flag = true.configuratorFlag
        XCTAssertEqual(flag, .enable, "configuratorFlag should be .enable when Bool is true")
    }

    /// Test Bool extension - configuratorFlag for false
    func testBoolExtensionFalse() {
        let flag = false.configuratorFlag
        XCTAssertEqual(flag, .disable, "configuratorFlag should be .disable when Bool is false")
    }
}
