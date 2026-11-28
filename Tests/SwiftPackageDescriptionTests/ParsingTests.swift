import ExecutorCore
import Foundation
import XCTest
@testable import SwiftPackageDescription

final class ParsingTests: XCTestCase {
    func testJsonParsing() throws {
        // When
        let model = try Bundle.module
            .json(SwiftPackageModel.self, forResource: "packages")

        // Then
        XCTAssertNotNil(model)
    }

    func testJsonParsingDifferentResources() throws {
        // When
        let model = try Bundle.module
            .json(SwiftPackageModel.self, forResource: "package_network_middle")

        // Then
        XCTAssertNotNil(model)
    }

    func testJsonParsingWithPackageHasPlugins() throws {
        // When
        let model = try Bundle.module
            .json(SwiftPackageModel.self, forResource: "package-dependency-injection-plugins")

        // Then
        XCTAssertNotNil(model)
    }

    func testParsingExposedLibraries() throws {
        // GIVEN

        // When
        let products = try Bundle.module
            .json(SwiftPackageModel.self, forResource: "packages")
            .products.map { $0.name }

        // Then
        let expected = [
            "CheckCI", "CodeCoverage", "DeployKit", "DestinationDevices", "ExecutorCore",
            "Format", "GitCommandLine", "SecurityKit", "SwiftPackage", "TestReport", "XcodeBuild",
            "LinterKit", "ArchiveKit", "SemanticVersionKit", "LoggingKitWrapper", "executor"
        ]
        XCTAssertEqual(products, expected)
    }

    func testParsingExposedLibrariesForDifferentResources() throws {
        // GIVEN

        // When
        let products = try Bundle.module
            .json(SwiftPackageModel.self, forResource: "package_network_middle")
            .products.map { $0.name }

        // Then
        let expected = [
            "NetworkingMiddle", "NetworkingMiddleTesting", "NetworkingMiddleMocking",
            "NetworkingMiddlePinning"
        ]
        XCTAssertEqual(products, expected)
    }
}
