import DestinationDevices
import ExecutorCore
import Path
import XCTest
@testable import XcodeBuild

final class XcodeBuildDocumentationServiceMergeMultiPlatformTests: XCTestCase {
    private var commandsService: XcodeBuildDocumentationExecutorServiceMock!
    private var fileManager: FileManagerMock!
    private var generateIndexFile: GenerateIndexFileConfiguratorMock!
    private var doccBuildDocumentationRunnerArguments: DoccBuildDocumentationRunnerArgumentsMock!
    private var buildDocumentationRunnerArguments: XcodeBuildDocumentationRunnerArgumentsMock!
    private var sut: XcodeBuildDocumentationServiceMergeMultiPlatform!

    // Combined.doccarchive is always placed in currentDirectoryPath
    private let currentDirectory = "/tmp"
    private var combinedArchivePath: AbsolutePath {
        // swiftlint:disable:next force_try
        try! AbsolutePath(validating: "\(currentDirectory)/Combined.doccarchive")
    }

    override func setUp() {
        super.setUp()
        commandsService = XcodeBuildDocumentationExecutorServiceMock()
        fileManager = FileManagerMock()
        fileManager.underlyingCurrentDirectoryPath = currentDirectory
        generateIndexFile = GenerateIndexFileConfiguratorMock()
        doccBuildDocumentationRunnerArguments = DoccBuildDocumentationRunnerArgumentsMock()
        doccBuildDocumentationRunnerArguments
            .buildForMultiDocumentationWithDoccArchivesDocumentationParametersDerivedDataReturnValue = []
        doccBuildDocumentationRunnerArguments
            .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReturnValue = []
        buildDocumentationRunnerArguments = XcodeBuildDocumentationRunnerArgumentsMock()
        sut = XcodeBuildDocumentationServiceMergeMultiPlatform(
            commandsService: commandsService,
            logger: LoggerWrapperMock(),
            fileManager: fileManager,
            generateIndexFile: generateIndexFile,
            doccBuildDocumentationArguments: doccBuildDocumentationRunnerArguments,
            buildDocumentationRunnerArguments: buildDocumentationRunnerArguments
        )
    }

    override func tearDown() {
        commandsService = nil
        fileManager = nil
        generateIndexFile = nil
        doccBuildDocumentationRunnerArguments = nil
        buildDocumentationRunnerArguments = nil
        sut = nil
        super.tearDown()
    }

    // MARK: - runXcodeBuild

    func test_runXcodeBuild_calls_build_once_per_platform() async throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS, .macOS])

        // WHEN
        try await sut.runXcodeBuild(parameters: parameters, verbose: false)

        // THEN
        XCTAssertEqual(buildDocumentationRunnerArguments.buildCallsCount, 2)
    }

    func test_runXcodeBuild_calls_documentation_once_per_platform() async throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS, .macOS])

        // WHEN
        try await sut.runXcodeBuild(parameters: parameters, verbose: false)

        // THEN
        XCTAssertEqual(buildDocumentationRunnerArguments.documentationCallsCount, 2)
    }

    func test_runXcodeBuild_calls_generateDoccArchives_twice_per_platform() async throws {
        // GIVEN – 2 platforms → 2 build + 2 doc = 4 calls total
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS, .macOS])

        // WHEN
        try await sut.runXcodeBuild(parameters: parameters, verbose: false)

        // THEN
        XCTAssertEqual(commandsService.generateDoccArchivesCallsCount, 4)
    }

    func test_runXcodeBuild_calls_generateDoccArchives_twice_for_single_platform() async throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS])

        // WHEN
        try await sut.runXcodeBuild(parameters: parameters, verbose: false)

        // THEN
        XCTAssertEqual(commandsService.generateDoccArchivesCallsCount, 2)
    }

    func test_runXcodeBuild_passes_environments_from_build_to_first_call() async throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS])
        let expectedEnvironments = ["SWIFT_EMIT_MODULE_INTERFACE": "YES"]
        buildDocumentationRunnerArguments.buildReturnValue = (["xcodebuild"], expectedEnvironments)

        // WHEN
        try await sut.runXcodeBuild(parameters: parameters, verbose: false)

        // THEN – first invocation forwards environments returned by build()
        let firstCall = try XCTUnwrap(commandsService.generateDoccArchivesReceivedInvocations.first)
        XCTAssertEqual(firstCall.environments, expectedEnvironments)
    }

    func test_runXcodeBuild_passes_empty_environments_to_documentation_phase() async throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS])

        // WHEN
        try await sut.runXcodeBuild(parameters: parameters, verbose: false)

        // THEN – second invocation (documentation phase) always uses [:]
        let secondCall = try XCTUnwrap(
            commandsService.generateDoccArchivesReceivedInvocations.dropFirst().first
        )
        XCTAssertEqual(secondCall.environments, [:])
    }

    func test_runXcodeBuild_propagates_build_arguments_error() async {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS])
        buildDocumentationRunnerArguments.buildThrowableError = NSError(domain: "build", code: 1)

        // WHEN / THEN
        await assertThrowsAsync { try await sut.runXcodeBuild(parameters: parameters, verbose: false) }
    }

    func test_runXcodeBuild_propagates_documentation_arguments_error() async {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS])
        buildDocumentationRunnerArguments.documentationThrowableError = NSError(domain: "doc", code: 1)

        // WHEN / THEN
        await assertThrowsAsync { try await sut.runXcodeBuild(parameters: parameters, verbose: false) }
    }

    func test_runXcodeBuild_propagates_generateDoccArchives_error() async {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(platforms: [.iOS])
        commandsService.generateDoccArchivesThrowableError = NSError(domain: "xcrun", code: 1)

        // WHEN / THEN
        await assertThrowsAsync { try await sut.runXcodeBuild(parameters: parameters, verbose: false) }
    }

    // MARK: - generateDocumentations (multiple archives → docc merge)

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
            XCTAssertEqual(error as? BuildInputParserError, .notFoundDoccArchives)
        }
    }

    func test_generate_documentations_calls_docc_merge_with_archive_paths() async throws {
        // GIVEN – merge call uses ["merge", archive1, archive2]
        let archiveA = try AbsolutePath(validating: "/path/to/ModuleA.doccarchive")
        let archiveB = try AbsolutePath(validating: "/path/to/ModuleB.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: [archiveA, archiveB],
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN – first docc call is the merge
        let mergeCall = try XCTUnwrap(commandsService.doccReceivedInvocations.first)
        XCTAssertEqual(mergeCall, ["merge", archiveA.pathString, archiveB.pathString])
    }

    func test_generate_documentations_calls_docc_twice_total() async throws {
        // GIVEN – 2 archives → 1 merge + 1 generate (via combined archive) = 2 total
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
        XCTAssertEqual(commandsService.doccCallsCount, 2)
    }

    func test_generate_documentations_removes_existing_combined_archive() async throws {
        // GIVEN – Combined.doccarchive already exists at currentDirectoryPath
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        fileManager.isDirectoryAtReturnValue = true

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: archives,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN – Combined.doccarchive is removed before merging
        XCTAssertTrue(fileManager.removeItemAtURLReceivedInvocations.contains(combinedArchivePath.path))
    }

    func test_generate_documentations_calls_buildForSingleDocumentation_with_combined_archive() async throws {
        // GIVEN
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: archives,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN – generates docs from Combined.doccarchive
        XCTAssertEqual(
            doccBuildDocumentationRunnerArguments
                .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount,
            1
        )
        let received = try XCTUnwrap(
            doccBuildDocumentationRunnerArguments
                .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedArguments
        )
        XCTAssertEqual(received.doccarchive, combinedArchivePath)
    }

    func test_generate_documentations_calls_generateIndexForDocumentations_once_with_all_archives(
    ) async throws {
        // GIVEN
        let archiveA = try AbsolutePath(validating: "/path/to/ModuleA.doccarchive")
        let archiveB = try AbsolutePath(validating: "/path/to/ModuleB.doccarchive")
        let hostingBasePath = "/repository/myapp"
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture(
            hostingBasePath: hostingBasePath
        )

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: [archiveA, archiveB],
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN – called once with the original (non-combined) archives
        XCTAssertEqual(generateIndexFile.generateIndexForDocumentationsCallsCount, 1)
        let received = try XCTUnwrap(generateIndexFile.generateIndexForDocumentationsReceivedArguments)
        XCTAssertEqual(received.doccArchives, [archiveA, archiveB])
        XCTAssertEqual(received.hostingBasePath, hostingBasePath)
    }

    func test_generate_documentations_does_not_call_generateIndexForDocumentation() async throws {
        // GIVEN
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccArchives: archives,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN – single-archive variant (not the plural one) is never called
        XCTAssertEqual(generateIndexFile.generateIndexForDocumentationCallsCount, 0)
    }

    func test_generate_documentations_propagates_docc_merge_error() async throws {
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

    func test_generate_documentations_propagates_buildForSingleDocumentation_error() async throws {
        // GIVEN
        let archives = try [AbsolutePath(validating: "/path/to/Module.doccarchive")]
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        doccBuildDocumentationRunnerArguments
            .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataThrowableError =
            NSError(domain: "docc", code: 1)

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

    // MARK: - generateDocumentations (single doccarchive overload)

    func test_generate_documentations_single_archive_calls_buildForSingleDocumentation() async throws {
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
        XCTAssertEqual(
            doccBuildDocumentationRunnerArguments
                .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount,
            1
        )
        let received = try XCTUnwrap(
            doccBuildDocumentationRunnerArguments
                .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedArguments
        )
        XCTAssertEqual(received.doccarchive, doccarchive)
    }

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

    func test_generate_documentations_single_archive_does_not_write_index() async throws {
        // GIVEN – the single-archive overload does NOT call generateIndexForDocumentations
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
        XCTAssertEqual(generateIndexFile.generateIndexForDocumentationsCallsCount, 0)
        XCTAssertEqual(generateIndexFile.generateIndexForDocumentationCallsCount, 0)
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

    func test_generate_documentations_single_archive_does_not_remove_output_when_not_exists() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        fileManager.isDirectoryAtReturnValue = false

        // WHEN
        try await sut.generateDocumentations(
            "/path/to/docc",
            doccarchive: doccarchive,
            documentationParameters: documentationParameters,
            derivedData: nil,
            verbose: false
        )

        // THEN
        XCTAssertEqual(fileManager.removeItemAtURLCallsCount, 0)
    }

    func test_generate_documentations_single_archive_propagates_buildForSingleDocumentation_error(
    ) async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        doccBuildDocumentationRunnerArguments
            .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataThrowableError =
            NSError(domain: "docc", code: 1)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.generateDocumentations(
                "/path/to/docc",
                doccarchive: doccarchive,
                documentationParameters: documentationParameters,
                derivedData: nil,
                verbose: false
            )
        }
    }

    func test_generate_documentations_single_archive_propagates_docc_error() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        commandsService.doccThrowableError = NSError(domain: "test", code: 1)

        // WHEN / THEN
        await assertThrowsAsync {
            try await sut.generateDocumentations(
                "/path/to/docc",
                doccarchive: doccarchive,
                documentationParameters: documentationParameters,
                derivedData: nil,
                verbose: false
            )
        }
    }

    // MARK: - generateDocumentation (single archive)

    func test_generate_documentation_calls_buildForSingleDocumentation() async throws {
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
        XCTAssertEqual(
            doccBuildDocumentationRunnerArguments
                .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataCallsCount,
            1
        )
        let received = try XCTUnwrap(
            doccBuildDocumentationRunnerArguments
                .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataReceivedArguments
        )
        XCTAssertEqual(received.doccarchive, doccarchive)
    }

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
        let received = try XCTUnwrap(generateIndexFile.generateIndexForDocumentationReceivedArguments)
        XCTAssertEqual(received.doccarchive, doccarchive)
        XCTAssertEqual(received.hostingBasePath, hostingBasePath)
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

    func test_generate_documentation_propagates_buildForSingleDocumentation_error() async throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/Module.doccarchive")
        let documentationParameters = try XcodeBuildDocumentationParameters.fixture()
        doccBuildDocumentationRunnerArguments
            .buildForSingleDocumentationWithDoccArchivesDocumentationParametersDerivedDataThrowableError =
            NSError(domain: "docc", code: 1)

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
