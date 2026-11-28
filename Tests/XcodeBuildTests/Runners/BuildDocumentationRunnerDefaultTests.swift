import ExecutorCore
import Foundation
import Path
import SwiftPackageDescription
import XCTest
@testable import XcodeBuild

final class BuildDocumentationRunnerDefaultTests: XCTestCase {
    private var service: XcodeBuildDocumentationServiceMock!
    private var spmCommand: SPMCommandMock!
    private var logger: LoggerWrapperMock!
    private var commands: XcodeBuildDocumentationExecutorServiceMock!
    private var filter: FilterDoccArchivesUseCaseMock!
    private var sut: BuildDocumentationRunnerDefault!
    private var tempDirectoryURL: URL!

    override func setUp() {
        super.setUp()
        service = XcodeBuildDocumentationServiceMock()
        spmCommand = SPMCommandMock()
        logger = LoggerWrapperMock()
        commands = XcodeBuildDocumentationExecutorServiceMock()
        filter = FilterDoccArchivesUseCaseMock()

        tempDirectoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDirectoryURL, withIntermediateDirectories: true)

        sut = BuildDocumentationRunnerDefault(
            service: service,
            spmCommand: spmCommand,
            logger: logger,
            commands: commands,
            filterDoccArchivesUseCase: filter
        )
    }

    override func tearDown() {
        service = nil
        spmCommand = nil
        logger = nil
        commands = nil
        filter = nil
        sut = nil
        try? FileManager.default.removeItem(at: tempDirectoryURL)
        tempDirectoryURL = nil
        super.tearDown()
    }

    // MARK: - Helpers

    /// Creates a real `.doccarchive` directory so `findDoccArchives` (filesystem-based) returns it.
    @discardableResult
    private func createDoccArchive(named name: String) throws -> AbsolutePath {
        let archiveURL = tempDirectoryURL.appendingPathComponent("\(name).doccarchive", isDirectory: true)
        try FileManager.default.createDirectory(at: archiveURL, withIntermediateDirectories: true)
        return try AbsolutePath(validating: archiveURL.path)
    }

    private func makeDerivedData() throws -> AbsolutePath {
        try AbsolutePath(validating: tempDirectoryURL.path)
    }

    // MARK: - fetchProducts

    func test_run_calls_spm_dump_package() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        XCTAssertEqual(spmCommand.dumpPackageCallsCount, 1)
    }

    func test_run_propagates_spm_error() async {
        // GIVEN
        spmCommand.dumpPackageThrowableError = NSError(domain: "spm", code: 1)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.run(
                parameters: .fixture(),
                documentationParameters: XcodeBuildDocumentationParameters.fixture(),
                verbose: false
            )
        }
    }

    // MARK: - runXcodeBuild

    func test_run_calls_xcodebuild_service() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: true
        )

        // THEN
        XCTAssertEqual(service.runXcodeBuildCallsCount, 1)
        XCTAssertEqual(service.runXcodeBuildReceivedArguments?.verbose, true)
    }

    func test_run_propagates_xcodebuild_error() async {
        // GIVEN
        service.runXcodeBuildThrowableError = NSError(domain: "xcodebuild", code: 1)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.run(
                parameters: .fixture(),
                documentationParameters: XcodeBuildDocumentationParameters.fixture(),
                verbose: false
            )
        }
    }

    // MARK: - filterDoccarchives

    func test_run_throws_not_found_when_no_doccarchives() async throws {
        // GIVEN – empty derived data directory, findDoccArchives returns []
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.run(
                parameters: .fixture(),
                documentationParameters: documentationParameters,
                verbose: false
            )
        } errorHandler: { error in
            XCTAssertEqual(
                error as? BuildInputParserError,
                .notFoundDocumentationArchivePath(derivedData)
            )
        }
    }

    func test_run_throws_when_filter_returns_empty() async throws {
        // GIVEN – one real archive exists but filter returns nothing
        try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = []

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.run(
                parameters: .fixture(),
                documentationParameters: documentationParameters,
                verbose: false
            )
        } errorHandler: { error in
            guard case BuildInputParserError.notFoundArchivePaths = error else {
                return XCTFail("Expected notFoundArchivePaths error, got \(error)")
            }
        }
    }

    func test_run_passes_archives_to_filter() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        XCTAssertEqual(filter.filterCallsCount, 1)
        let received = try XCTUnwrap(filter.filterReceivedArguments)
        XCTAssertTrue(received.archives.contains(archive))
    }

    func test_run_passes_products_to_filter() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]
        spmCommand.dumpPackageReturnValue = .fixture(productNames: ["ProductA", "ProductB"])

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        let received = try XCTUnwrap(filter.filterReceivedArguments)
        XCTAssertEqual(received.products, ["ProductA", "ProductB"])
    }

    func test_run_passes_exclude_schemes_to_filter() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let expectedExcludes = ["ModuleB", "ModuleC"]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(
            derivedData: derivedData,
            excludeSchemes: expectedExcludes
        )
        filter.filterReturnValue = [archive]

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        let received = try XCTUnwrap(filter.filterReceivedArguments)
        XCTAssertEqual(received.excludeSchemes, expectedExcludes)
    }

    // MARK: - doccPath

    func test_run_fetches_docc_path() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        XCTAssertEqual(commands.doccPathCallsCount, 1)
    }

    func test_run_propagates_docc_path_error() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]
        commands.doccPathThrowableError = NSError(domain: "docc", code: 1)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.run(
                parameters: .fixture(),
                documentationParameters: documentationParameters,
                verbose: false
            )
        }
    }

    // MARK: - Single vs multiple archive dispatch

    func test_run_calls_generate_documentation_when_single_archive() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        XCTAssertEqual(service.generateDocumentationCallsCount, 1)
        XCTAssertEqual(service.generateDocumentationsMultipleCallsCount, 0)
    }

    func test_run_calls_generate_documentations_when_multiple_archives() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "ModuleA")
        let archiveFake = try AbsolutePath(validating: "/tmp/ModuleB.doccarchive")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive, archiveFake]

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        XCTAssertEqual(service.generateDocumentationsMultipleCallsCount, 1)
        XCTAssertEqual(service.generateDocumentationCallsCount, 0)
    }

    func test_run_passes_docc_path_to_generate_documentation() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "Module")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive]
        let expectedDoccPath = "/usr/bin/docc"
        commands.doccPathReturnValue = expectedDoccPath

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        XCTAssertEqual(service.generateDocumentationReceivedArguments?.doccPath, expectedDoccPath)
    }

    func test_run_passes_docc_path_to_generate_documentations() async throws {
        // GIVEN
        let archive = try createDoccArchive(named: "ModuleA")
        let archiveFake = try AbsolutePath(validating: "/tmp/ModuleB.doccarchive")
        let derivedData = try makeDerivedData()
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(derivedData: derivedData)
        filter.filterReturnValue = [archive, archiveFake]
        let expectedDoccPath = "/usr/bin/docc"
        commands.doccPathReturnValue = expectedDoccPath

        // WHEN
        try await sut.run(
            parameters: .fixture(),
            documentationParameters: documentationParameters,
            verbose: false
        )

        // THEN
        XCTAssertEqual(service.generateDocumentationsMultipleReceivedArguments?.doccPath, expectedDoccPath)
    }
}
