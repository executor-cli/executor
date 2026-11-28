import Foundation
import TestResources
import XCTest
@testable import CodeCoverage

class SwiftParsingTests: XCTestCase {
    func testJsonParsing() throws {
        let data = try TestResources.swift53()
        let factory = SwiftCoverageFactory()
        _ = try factory.parser().parse(data)
    }
}
