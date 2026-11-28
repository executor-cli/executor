import ExecutorCore
import Path
import XCTest
@testable import XcodeBuild

final class XcodeBuildDocumentationServiceMergeTests: XCTestCase {
    private var commandsService: XcodeBuildDocumentationExecutorServiceMock!
    private var fileManager: FileManagerMock!
    private var generateIndexFile: GenerateIndexFileConfiguratorMock!
    private var generateDocumentationConfigurator: GenerateDocumentationConfiguratorMock!
    private var sut: XcodeBuildDocumentationServiceMerge!

    override func setUp() {
        super.setUp()
        commandsService = XcodeBuildDocumentationExecutorServiceMock()
        fileManager = FileManagerMock()
        fileManager.underlyingCurrentDirectoryPath = "/tmp"
        generateIndexFile = GenerateIndexFileConfiguratorMock()
        generateDocumentationConfigurator = GenerateDocumentationConfiguratorMock()
        sut = XcodeBuildDocumentationServiceMerge(
            commandsService: commandsService,
            logger: LoggerWrapperMock(),
            fileManager: fileManager,
            generateIndexFile: generateIndexFile,
            generateDocumentationConfigurator: generateDocumentationConfigurator
        )
    }

    override func tearDown() {
        commandsService = nil
        fileManager = nil
        generateIndexFile = nil
        generateDocumentationConfigurator = nil
        sut = nil
        super.tearDown()
    }

    // MARK: - generateDocumentations (multiple archives)

    func test_generate_documentations_throws_when_docc_archives_is_empty() async throws {
        // GIVEN
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.generateDocumentations(
                "/path/to/docc",
                doccArchives: [],
                documentationParameters: documentationParameters,
                derivedData: nil,
                verbose: false
            )
        } errorHandler: { error in
            XCTAssertEqual(
                error as? BuildInputParserError,
                .notFoundDoccArchives
            )
        }
    }

    func test_generate_documentations_calls_docc_merge_with_archive_paths() async throws {
        // GIVEN
        let archives = try [
            AbsolutePath(validating: "/path/to/ModuleA.doccarchive"),
            AbsolutePath(validating: "/path/to/ModuleB.doccarchive")
        ]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: archives,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertGreaterThanOrEqual(commandsService.doccCallsCount, 1)
        let mergeArguments = try XCTUnwrap(commandsService.doccReceivedInvocations.first)
        XCTAssertEqual(mergeArguments.first, "merge")
        XCTAssertEqual(mergeArguments.dropFirst().sorted(), archives.map(\.pathString).sorted())
    }

    func test_generate_documentations_removes_combined_archive_when_it_exists() async throws {
        // GIVEN
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        // First isDirectory call is for combinedDoccArchives, return true to trigger removal
        fileManager.isDirectoryAtClosure = { [weak self] _ in
            guard let self else { return false }

            let isFirst = fileManager.isDirectoryAtCallsCount == 1
            return isFirst ? true : false
        }

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: archives,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertGreaterThanOrEqual(fileManager.removeItemAtURLCallsCount, 1)
        let removedURL = try XCTUnwrap(fileManager.removeItemAtURLReceivedInvocations.first)
        XCTAssertTrue(removedURL.path.hasSuffix("Combined.doccarchive"))
    }

    func test_generate_documentations_does_not_remove_combined_archive_when_not_exists() async throws {
        // GIVEN
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        fileManager.isDirectoryAtReturnValue = false

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: archives,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(fileManager.removeItemAtURLCallsCount, 0)
    }

    func test_generate_documentations_calls_generate_index_for_documentations() async throws {
        // GIVEN
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let hostingBasePath = "/repository/myapp"
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(
            hostingBasePath: hostingBasePath
        )

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: archives,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(generateIndexFile.generateIndexForDocumentationsCallsCount, 1)
        let receivedArgs = try XCTUnwrap(generateIndexFile.generateIndexForDocumentationsReceivedArguments)
        XCTAssertEqual(receivedArgs.hostingBasePath, hostingBasePath)
    }

    func test_generate_documentations_propagates_docc_error() async throws {
        // GIVEN
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        commandsService.doccThrowableError = NSError(domain: "test", code: 1)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.generateDocumentations(
                "/path/to/docc",
                doccArchives: archives,
                documentationParameters: documentationParameters,
                derivedData: nil,
                verbose: false
            )
        }
    }

    // MARK: - generateDocumentations (single archive)

    func test_generate_documentations_single_archive_calls_docc() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(commandsService.doccCallsCount, 1)
    }

    func test_generate_documentations_single_archive_calls_generate_index_for_documentations() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let hostingBasePath = "/repository/myapp"
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(
            hostingBasePath: hostingBasePath
        )

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(generateIndexFile.generateIndexForDocumentationsCallsCount, 1)
        let receivedArgs = try XCTUnwrap(generateIndexFile.generateIndexForDocumentationsReceivedArguments)
        XCTAssertEqual(receivedArgs.hostingBasePath, hostingBasePath)
        XCTAssertEqual(receivedArgs.doccArchives, [])
    }

    func test_generate_documentations_single_archive_removes_output_path_when_it_exists() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let outputPath = try AbsolutePath(validating: "/path/to/output")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(outputPath: outputPath)
        fileManager.isDirectoryAtReturnValue = true

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(fileManager.removeItemAtURLCallsCount, 1)
        let removedURL = try XCTUnwrap(fileManager.removeItemAtURLReceivedInvocations.first)
        XCTAssertEqual(removedURL, outputPath.path)
    }

    // MARK: - generateDocumentation (single archive)

    func test_generate_documentation_calls_docc() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()

        // WHEN
        try await sut.generateDocumentation(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(commandsService.doccCallsCount, 1)
    }

    func test_generate_documentation_calls_generate_index_for_documentation() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let hostingBasePath = "/repository/myapp"
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(
            hostingBasePath: hostingBasePath
        )

        // WHEN
        try await sut.generateDocumentation(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(generateIndexFile.generateIndexForDocumentationCallsCount, 1)
        let receivedArgs = try XCTUnwrap(generateIndexFile.generateIndexForDocumentationReceivedArguments)
        XCTAssertEqual(receivedArgs.doccarchive, doccarchive)
        XCTAssertEqual(receivedArgs.hostingBasePath, hostingBasePath)
    }

    func test_generate_documentation_removes_output_path_when_it_exists() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let outputPath = try AbsolutePath(validating: "/path/to/output")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(outputPath: outputPath)
        fileManager.isDirectoryAtReturnValue = true

        // WHEN
        try await sut.generateDocumentation(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(fileManager.removeItemAtURLCallsCount, 1)
        let removedURL = try XCTUnwrap(fileManager.removeItemAtURLReceivedInvocations.first)
        XCTAssertEqual(removedURL, outputPath.path)
    }

    func test_generate_documentation_does_not_remove_output_path_when_not_exists() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        fileManager.isDirectoryAtReturnValue = false

        // WHEN
        try await sut.generateDocumentation(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(fileManager.removeItemAtURLCallsCount, 0)
    }

    func test_generate_documentation_propagates_docc_error() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        commandsService.doccThrowableError = NSError(domain: "test", code: 1)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.generateDocumentation(
                "/path/to/docc",
                doccarchive: doccarchive,
                documentationParameters: documentationParameters,
                derivedData: nil,
                verbose: false
            )
        }
    }
}
