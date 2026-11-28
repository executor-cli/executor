import Path
import XCTest
@testable import XcodeBuild

/// Integration tests for `DoccBuildDocumentationRunnerArgumentsDefault`.
/// The struct uses `GenerateDocumentationConfigurator()` with real defaults,
/// so these tests verify the actual argument arrays that are produced.
///
/// Key behavioral difference between the two methods:
/// - `buildForMultiDocumentation`: uses `setOutputPaths(_:for:)` → appends archive name to
///   output path; uses `setHostingBasePath(using:doccarchive:)` → archive name is always
///   included in the hosting path (even when nil base path is supplied).
/// - `buildForSingleDocumentation`: uses `setOutputPath(_:)` → flat output path; uses
///   `setHostingBasePath(_:)` → omits the flag entirely when nil.
final class DoccBuildDocumentationRunnerArgumentsDefaultTests: XCTestCase {
    // MARK: - Helpers

    private let sut = DoccBuildDocumentationRunnerArgumentsDefault()
    private let archiveName = "MyLibrary"
    private var tempDirectoryURL: URL!

    override func setUp() {
        super.setUp()
        tempDirectoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDirectoryURL, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDirectoryURL)
        tempDirectoryURL = nil
        super.tearDown()
    }

    private func makeArchive() throws -> AbsolutePath {
        try AbsolutePath(validating: "/path/to/\(archiveName).doccarchive")
    }

    private func makeDocParams(
        hostingBasePath: String? = nil
    ) throws -> XcodeBuildDocumentationParameters {
        let output = try AbsolutePath(validating: tempDirectoryURL.path)
        return try XcodeBuildDocumentationParameters.fixture(
            outputPath: output,
            hostingBasePath: hostingBasePath
        )
    }

    // MARK: - buildForMultiDocumentation: convert arguments

    func test_buildForMulti_includes_convert_command() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("convert"))
    }

    func test_buildForMulti_includes_archive_path() throws {
        // GIVEN
        let archive = try makeArchive()
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: archive,
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains(archive.pathString))
    }

    // MARK: - buildForMultiDocumentation: index & fallbacks

    func test_buildForMulti_includes_emit_lmdb_index() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--emit-lmdb-index"))
    }

    func test_buildForMulti_includes_fallback_display_name() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--fallback-display-name"))
        XCTAssertTrue(args.contains(archiveName))
    }

    func test_buildForMulti_includes_fallback_bundle_identifier() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--fallback-bundle-identifier"))
    }

    func test_buildForMulti_includes_fallback_bundle_version_0_0_0() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--fallback-bundle-version"))
        XCTAssertTrue(args.contains("0.0.0"))
    }

    // MARK: - buildForMultiDocumentation: output path (includes archive subdirectory)

    func test_buildForMulti_output_path_includes_archive_name_subdirectory() throws {
        // GIVEN
        let outputPath = try AbsolutePath(validating: tempDirectoryURL.path)
        let archive = try makeArchive()
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: archive,
            documentationParameters: params,
            derivedData: nil
        )

        // THEN – setOutputPaths appends the archive's basenameWithoutExt to the output path
        XCTAssertTrue(args.contains("--output-path"))
        XCTAssertTrue(args.contains(outputPath.appending(component: archiveName).pathString))
    }

    // MARK: - buildForMultiDocumentation: additional symbol graph

    func test_buildForMulti_includes_additional_symbol_graph_when_derivedData_set() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/tmp/derivedData")
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: derivedData
        )

        // THEN
        XCTAssertTrue(args.contains("--additional-symbol-graph-dir"))
        let expectedDir = derivedData
            .appending(component: XcodeBuildConstantParameter.symbolGraphsDirectoryName.rawValue)
            .pathString
        XCTAssertTrue(args.contains(expectedDir))
    }

    func test_buildForMulti_excludes_additional_symbol_graph_when_derivedData_nil() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertFalse(args.contains("--additional-symbol-graph-dir"))
    }

    // MARK: - buildForMultiDocumentation: hosting base path

    func test_buildForMulti_hosting_base_path_uses_archive_name_when_no_hosting_set() throws {
        // GIVEN – setHostingBasePath(using:doccarchive:) with nil → falls back to archive name
        let params = try makeDocParams(hostingBasePath: nil)

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--hosting-base-path"))
        XCTAssertTrue(args.contains(archiveName))
    }

    func test_buildForMulti_hosting_base_path_appends_archive_name_to_path() throws {
        // GIVEN
        let hostingBasePath = "group/project"
        let params = try makeDocParams(hostingBasePath: hostingBasePath)

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN – archive name is appended: "group/project/MyLibrary"
        XCTAssertTrue(args.contains("--hosting-base-path"))
        XCTAssertTrue(args.contains("\(hostingBasePath)/\(archiveName)"))
    }

    // MARK: - buildForMultiDocumentation: catalog & link support flags

    func test_buildForMulti_includes_allow_arbitrary_catalog_directories() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--allow-arbitrary-catalog-directories"))
    }

    func test_buildForMulti_includes_experimental_external_link_support() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForMultiDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--enable-experimental-external-link-support"))
    }

    // MARK: - buildForSingleDocumentation: convert arguments

    func test_buildForSingle_includes_convert_command() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("convert"))
    }

    func test_buildForSingle_includes_archive_path() throws {
        // GIVEN
        let archive = try makeArchive()
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: archive,
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains(archive.pathString))
    }

    // MARK: - buildForSingleDocumentation: index & fallbacks

    func test_buildForSingle_includes_emit_lmdb_index() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--emit-lmdb-index"))
    }

    func test_buildForSingle_includes_fallback_display_name() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--fallback-display-name"))
        XCTAssertTrue(args.contains(archiveName))
    }

    func test_buildForSingle_includes_fallback_bundle_version_0_0_0() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--fallback-bundle-version"))
        XCTAssertTrue(args.contains("0.0.0"))
    }

    // MARK: - buildForSingleDocumentation: output path (flat, no archive subdirectory)

    func test_buildForSingle_output_path_is_flat_without_archive_subdirectory() throws {
        // GIVEN
        let outputPath = try AbsolutePath(validating: tempDirectoryURL.path)
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN – setOutputPath uses the path as-is (no archive name appended)
        XCTAssertTrue(args.contains("--output-path"))
        XCTAssertTrue(args.contains(outputPath.pathString))
        XCTAssertFalse(args.contains(outputPath.appending(component: archiveName).pathString))
    }

    // MARK: - buildForSingleDocumentation: additional symbol graph

    func test_buildForSingle_includes_additional_symbol_graph_when_derivedData_set() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/tmp/derivedData")
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: derivedData
        )

        // THEN
        XCTAssertTrue(args.contains("--additional-symbol-graph-dir"))
        let expectedDir = derivedData
            .appending(component: XcodeBuildConstantParameter.symbolGraphsDirectoryName.rawValue)
            .pathString
        XCTAssertTrue(args.contains(expectedDir))
    }

    func test_buildForSingle_excludes_additional_symbol_graph_when_derivedData_nil() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertFalse(args.contains("--additional-symbol-graph-dir"))
    }

    // MARK: - buildForSingleDocumentation: hosting base path

    func test_buildForSingle_includes_hosting_base_path_when_set() throws {
        // GIVEN
        let hostingBasePath = "group/project"
        let params = try makeDocParams(hostingBasePath: hostingBasePath)

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN – flat hosting path, archive name NOT appended
        XCTAssertTrue(args.contains("--hosting-base-path"))
        XCTAssertTrue(args.contains(hostingBasePath))
    }

    func test_buildForSingle_excludes_hosting_base_path_when_nil() throws {
        // GIVEN – setHostingBasePath(nil) → no flag at all (unlike multi which falls back to archive name)
        let params = try makeDocParams(hostingBasePath: nil)

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertFalse(args.contains("--hosting-base-path"))
    }

    // MARK: - buildForSingleDocumentation: catalog & link support flags

    func test_buildForSingle_includes_allow_arbitrary_catalog_directories() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--allow-arbitrary-catalog-directories"))
    }

    func test_buildForSingle_includes_experimental_external_link_support() throws {
        // GIVEN
        let params = try makeDocParams()

        // WHEN
        let args = try sut.buildForSingleDocumentation(
            withDoccArchives: makeArchive(),
            documentationParameters: params,
            derivedData: nil
        )

        // THEN
        XCTAssertTrue(args.contains("--enable-experimental-external-link-support"))
    }
}
