import Foundation
import TestResources
import XCTest
@testable import CodeCoverage

class XcodeParsingTests: XCTestCase {
    func testJsonParsing() throws {
        let data = try TestResources.xcode12()
        let factory = XcodeCoverageFactory()
        _ = try factory.parser().parse(data)
    }
}
