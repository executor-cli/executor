import Path
import XCTest
@testable import XcodeBuild

final class GenerateDocumentationConfiguratorTests: XCTestCase {
    func test_set_default_arguments() throws {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let doccarchive = try AbsolutePath(validating: "/path/to/executor.doccarchive")

        // WHEN
        let underTests = generateDocumentationConfigurator.setDefaultsArguments(
            for: doccarchive
        )

        // THEN
        let expected: [String] = [
            "process-archive",
            "transform-for-static-hosting",
            doccarchive.pathString
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_set_output_path() throws {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let outputPath = try AbsolutePath(validating: "/path/to/public")

        // WHEN
        let underTests = try generateDocumentationConfigurator.setOutputPath(outputPath)

        // THEN
        let expected: [String] = [
            "--output-path",
            outputPath.pathString
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_set_output_paths() throws {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let outputPath = try AbsolutePath(validating: "/path/to/public")
        let doccarchive = try AbsolutePath(validating: "/path/to/executor.doccarchive")

        // WHEN
        let underTests = try generateDocumentationConfigurator.setOutputPaths(
            outputPath,
            for: doccarchive
        )
        // THEN
        let expected: [String] = [
            "--output-path",
            outputPath.appending(component: "executor").pathString
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_set_hosting_path() {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let hostingPath = "group_repository/project_repository"

        // WHEN
        let underTests = generateDocumentationConfigurator.setHostingBasePath(hostingPath)

        // THEN
        let expected: [String] = [
            "--hosting-base-path",
            hostingPath
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_set_hosting_path_with_empty_hosting() {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )

        // WHEN
        let underTests = generateDocumentationConfigurator.setHostingBasePath(nil)

        // THEN
        let expected: [String] = [
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_set_hosting_path_using_doc_parameter_empty_hosting() throws {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let parameters = try XcodeBuildDocumentationParameters.fixture(hostingBasePath: nil)
        let doccarchive = try AbsolutePath(validating: "/path/to/executor.doccarchive")

        // WHEN
        let underTests = generateDocumentationConfigurator.setHostingBasePath(
            using: parameters, doccarchive: doccarchive
        )

        // THEN
        let expected: [String] = [
            "--hosting-base-path",
            "executor"
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_set_hosting_path_using_doc_parameter_and_doc_archive() throws {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let hostingPath = "group_repository/project_repository"
        let doccarchive = try AbsolutePath(validating: "/path/to/executor.doccarchive")
        let parameters = try XcodeBuildDocumentationParameters.fixture(hostingBasePath: hostingPath)

        // WHEN
        let underTests = generateDocumentationConfigurator.setHostingBasePath(
            using: parameters,
            doccarchive: doccarchive
        )

        // THEN
        let expected: [String] = [
            "--hosting-base-path",
            "group_repository/project_repository/executor"
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_setAdditionalSymbolGraph() throws {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let derivedData = try AbsolutePath(validating: "/path/to/derivedData")

        // WHEN
        let underTests = generateDocumentationConfigurator.setAdditionalSymbolGraph(
            inside: derivedData, enabled: true
        )

        // THEN
        let expected: [String] = [
            "--additional-symbol-graph-dir",
            "/path/to/derivedData/\(XcodeBuildConstantParameter.symbolGraphsDirectoryName.rawValue)"
        ]

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_setAdditionalSymbolGraph_when_is_not_enabled() throws {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )
        let derivedData = try AbsolutePath(validating: "/path/to/derivedData")

        // WHEN
        let underTests = generateDocumentationConfigurator.setAdditionalSymbolGraph(
            inside: derivedData, enabled: false
        )

        // THEN
        let expected: [String] = []

        XCTAssertEqual(underTests.build(), expected)
    }

    func test_setAdditionalSymbolGraph_when_derived_data_is_not_present() {
        // GIVEN
        let generateDocumentationConfigurator = GenerateDocumentationConfigurator(
            arguments: [],
            fileManager: CreateFolderServiceMock()
        )

        // WHEN
        let underTests = generateDocumentationConfigurator.setAdditionalSymbolGraph(
            inside: nil, enabled: true
        )

        // THEN
        let expected: [String] = []

        XCTAssertEqual(underTests.build(), expected)
    }
}
