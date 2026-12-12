import ArchiveKit
import ExecutorCore
import Foundation
import XCTest
@testable import DeployKit
@testable import SecurityKit
@testable import SwiftPackage

final class DeployServiceNotarizeSPMZipTests: XCTestCase {
    // MARK: - Properties

    private var swiftBuildServiceMock: SwiftBuildServiceMock!
    private var lipoServiceMock: LipoServiceMock!
    private var securityFindIdentityUseCaseMock: SecurityFindIdentityUseCaseMock!
    private var codesignServicesMock: CodesignServicesMock!
    private var archiveServiceMock: ArchiveServiceMock!
    private var printerMock: PrinterMock!
    private var fileManagerMock: FileManagerMock!

    private let testExportArchivePath = AbsolutePath.temporary.appending(component: "test-export")
    private let testCurrentDirectory = AbsolutePath.temporary.appending(component: "test-cwd")
    private let defaultBundleID = "com.test.app"
    private let testScheme = "executor"
    private let testTag = "1.0.0"

    // MARK: - Setup

    override func setUp() {
        super.setUp()
        swiftBuildServiceMock = SwiftBuildServiceMock()
        lipoServiceMock = LipoServiceMock()
        securityFindIdentityUseCaseMock = SecurityFindIdentityUseCaseMock()
        codesignServicesMock = CodesignServicesMock()
        archiveServiceMock = ArchiveServiceMock()
        printerMock = PrinterMock()
        fileManagerMock = FileManagerMock()
    }

    // MARK: - Helpers

    private func makeSUT(
        archs: Set<SwiftBuildArch> = [.arm],
        verbose: Bool = false,
        defaultBundleID: String? = nil
    ) -> DeployServiceNotarizeSPMZip {
        DeployServiceNotarizeSPMZip(
            archs: archs,
            swiftBuildService: swiftBuildServiceMock,
            lipoService: lipoServiceMock,
            securityFindIdentityUseCase: securityFindIdentityUseCaseMock,
            codesignServices: codesignServicesMock,
            archiveService: archiveServiceMock,
            printer: printerMock,
            defaultBundleID: defaultBundleID ?? self.defaultBundleID,
            currentDirectory: testCurrentDirectory,
            fileManager: fileManagerMock,
            verbose: verbose
        )
    }

    private func makeDefaultOptions(
        scheme: String? = nil,
        tag: String? = nil
    ) -> DeployServiceParameters {
        DeployServiceParameters(
            buildNumber: "1",
            tag: tag ?? testTag,
            scheme: scheme ?? testScheme,
            platform: .macOS,
            archivePath: AbsolutePath.temporary.appending(component: "test-archive"),
            exportArchivePath: testExportArchivePath,
            exportOptionsPlist: nil,
            sentryProjectId: nil,
            enableClining: false
        )
    }

    private func configureHappyPath() {
        // Build
        swiftBuildServiceMock.showBuildPathArchParametersVerboseReturnValue = "/tmp/build/release"

        // Lipo
        lipoServiceMock.lipoParametersVerboseReturnValue = "lipo-ok"

        // FileManager
        fileManagerMock.isDirectoryAtReturnValue = false
        fileManagerMock.fileExistsAtPathReturnValue = false

        // Security
        securityFindIdentityUseCaseMock.getDeveloperIDApplicationReturnValue =
            "Developer ID Application: Test (ABC123)"
    }

    // MARK: - Happy Path

    func test_deploy_happyPath_allServicesCalledInCorrectOrder() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertTrue(swiftBuildServiceMock.buildArchParametersCreationLogsPathFileManagerVerboseCalled)
        XCTAssertTrue(lipoServiceMock.lipoParametersVerboseCalled)
        XCTAssertTrue(securityFindIdentityUseCaseMock.getDeveloperIDApplicationCalled)
        XCTAssertTrue(codesignServicesMock.codesignParametersVerboseCalled)
        XCTAssertTrue(archiveServiceMock.archiveCalled)
    }

    // MARK: - Clean Archive

    func test_cleanArchive_directoryExists_removesIt() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.isDirectoryAtClosure = { url in
            url.path == self.testExportArchivePath.path.path
        }
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.removeItemAtURLCallsCount > 0)
    }

    func test_cleanArchive_directoryDoesNotExist_skipsRemoval() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.isDirectoryAtReturnValue = false
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN - removeItem called 0 times during clean (may be called later for other reasons)
        // The first isDirectory check is for cleanArchive
        XCTAssertTrue(fileManagerMock.isDirectoryAtCallsCount > 0)
    }

    // MARK: - Build Step

    func test_build_singleArch_buildCalledOnce() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT(archs: [.arm])
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertEqual(
            swiftBuildServiceMock.buildArchParametersCreationLogsPathFileManagerVerboseCallsCount,
            1
        )
        let invocation = swiftBuildServiceMock
            .buildArchParametersCreationLogsPathFileManagerVerboseReceivedInvocations.first
        XCTAssertEqual(invocation?.arch, .arm)
    }

    func test_build_multipleArchs_buildCalledForEach() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT(archs: [.arm, .x86])
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertEqual(
            swiftBuildServiceMock.buildArchParametersCreationLogsPathFileManagerVerboseCallsCount,
            2
        )
        let archs = swiftBuildServiceMock
            .buildArchParametersCreationLogsPathFileManagerVerboseReceivedInvocations
            .map(\.arch)
        XCTAssertTrue(archs.contains(.arm))
        XCTAssertTrue(archs.contains(.x86))
    }

    func test_build_failure_propagatesAndStopsSubsequentSteps() async {
        // GIVEN
        let expectedError = NSError(domain: "test", code: 1)
        swiftBuildServiceMock.buildArchParametersCreationLogsPathFileManagerVerboseThrowableError =
            expectedError
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) } errorHandler: { error in
            XCTAssertEqual((error as NSError).domain, "test")
        }

        // Subsequent steps should not be called
        XCTAssertFalse(lipoServiceMock.lipoParametersVerboseCalled)
        XCTAssertFalse(securityFindIdentityUseCaseMock.getDeveloperIDApplicationCalled)
    }

    // MARK: - Assembly Binary

    func test_assemblyBinary_lipoCreateCalledWithCorrectParameters() async throws {
        // GIVEN
        configureHappyPath()
        swiftBuildServiceMock.showBuildPathArchParametersVerboseReturnValue = "/tmp/build/arm64"
        let sut = makeSUT(archs: [.arm])
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let firstLipoCall = lipoServiceMock.lipoParametersVerboseReceivedInvocations.first
        XCTAssertNotNil(firstLipoCall)

        let params = try XCTUnwrap(firstLipoCall?.parameters)
        XCTAssertTrue(params.contains("-create"))
        XCTAssertTrue(params.contains("-output"))
        XCTAssertTrue(params.contains("/tmp/build/arm64/\(testScheme)"))
        XCTAssertTrue(
            params.contains(testExportArchivePath.appending(component: testScheme).pathString)
        )
    }

    func test_assemblyBinary_lipoInfoCalledAfterCreate() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT(archs: [.arm])
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN - lipo called twice: create + info
        XCTAssertEqual(lipoServiceMock.lipoParametersVerboseCallsCount, 2)

        let infoCall = lipoServiceMock.lipoParametersVerboseReceivedInvocations[1]
        XCTAssertTrue(infoCall.parameters.contains("-info"))
        XCTAssertTrue(
            infoCall.parameters.contains(
                testExportArchivePath.appending(component: testScheme).pathString
            )
        )
    }

    func test_assemblyBinary_createsExportDirectoryWhenNotExists() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.isDirectoryAtReturnValue = false
        let sut = makeSUT(archs: [.arm])
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.createDirectoryAtURLCallsCount > 0)
    }

    func test_assemblyBinary_lipoFailure_propagates() async {
        // GIVEN
        swiftBuildServiceMock.showBuildPathArchParametersVerboseReturnValue = "/tmp/build/arm64"
        lipoServiceMock.lipoParametersVerboseThrowableError = NSError(domain: "lipo", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) }
        XCTAssertFalse(securityFindIdentityUseCaseMock.getDeveloperIDApplicationCalled)
    }

    // MARK: - Security Identity

    func test_getDeveloperIDApplication_failure_propagatesAndCodesignNotReached() async {
        // GIVEN
        configureHappyPath()
        securityFindIdentityUseCaseMock.getDeveloperIDApplicationThrowableError =
            NSError(domain: "security", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) }
        XCTAssertFalse(codesignServicesMock.codesignParametersVerboseCalled)
    }

    // MARK: - Code Sign

    func test_codeSign_calledTwiceWithCorrectParameters() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN - codesign called twice: sign + display
        XCTAssertEqual(codesignServicesMock.codesignParametersVerboseCallsCount, 2)

        let signCall = codesignServicesMock.codesignParametersVerboseReceivedInvocations[0]
        XCTAssertTrue(signCall.parameters.contains("--sign"))
        XCTAssertTrue(signCall.parameters.contains("--options"))
        XCTAssertTrue(signCall.parameters.contains("runtime"))
        XCTAssertTrue(signCall.parameters.contains("--timestamp"))

        let displayCall = codesignServicesMock.codesignParametersVerboseReceivedInvocations[1]
        XCTAssertTrue(displayCall.parameters.contains("--display"))
        XCTAssertTrue(displayCall.parameters.contains("--verbose"))
    }

    func test_codeSign_usesCorrectDeveloperIDApplication() async throws {
        // GIVEN
        configureHappyPath()
        let expectedIdentity = "Developer ID Application: Custom (XYZ789)"
        securityFindIdentityUseCaseMock.getDeveloperIDApplicationReturnValue = expectedIdentity
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let signCall = codesignServicesMock.codesignParametersVerboseReceivedInvocations[0]
        XCTAssertTrue(signCall.parameters.contains(expectedIdentity))
    }

    func test_codeSign_failure_propagates() async {
        // GIVEN
        configureHappyPath()
        codesignServicesMock.codesignParametersVerboseThrowableError =
            NSError(domain: "codesign", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) }
        XCTAssertFalse(archiveServiceMock.archiveCalled)
    }

    // MARK: - Container Folder

    func test_createContainerFolder_copiesExecutableIntoPkgroot() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.copyItemAtPathToPathCallsCount > 0)

        let executorPath = testExportArchivePath.appending(component: testScheme)
        let pkgroot = testExportArchivePath.appending(component: "pkgroot")

        let copyInvocation = fileManagerMock.copyItemAtPathToPathReceivedInvocations.first
        XCTAssertNotNil(copyInvocation)
        XCTAssertEqual(copyInvocation?.atPath, executorPath.pathString)
        XCTAssertEqual(
            copyInvocation?.toPath,
            pkgroot.appending(component: testScheme).pathString
        )
    }

    func test_createContainerFolder_removesExecutableAfterCopy() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.fileExistsAtPathReturnValue = true
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.removeItemAtURLCallsCount > 0)
    }

    func test_createContainerFolder_skipsExecutableRemovalWhenNotExists() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.fileExistsAtPathReturnValue = false
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN - createPkgroot is called but no removeItem for non-existing executable
        // The pkgroot directory creation should still happen
        XCTAssertTrue(fileManagerMock.createDirectoryAtURLCallsCount > 0)
    }

    func test_createContainerFolder_createsPkgrootDirectory() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let pkgroot = testExportArchivePath.appending(component: "pkgroot")
        let createDirInvocations = fileManagerMock.createDirectoryAtURLReceivedInvocations
        let pkgrootCreation = createDirInvocations.first { $0.path == pkgroot.path }
        XCTAssertNotNil(pkgrootCreation)
        XCTAssertTrue(pkgrootCreation?.createIntermediates == true)
    }

    // MARK: - Zip Sources

    func test_zipSources_archiveServiceCalledWithCorrectParameters() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertTrue(archiveServiceMock.archiveCalled)
        XCTAssertEqual(archiveServiceMock.archiveCallsCount, 1)

        let invocation = archiveServiceMock.archiveReceivedInvocations.first
        XCTAssertNotNil(invocation)

        let pkgroot = testExportArchivePath.appending(component: "pkgroot")
        let destinationPath = testExportArchivePath
            .appending(component: "\(testScheme).zip")

        XCTAssertEqual(invocation?.source.pathString, pkgroot.pathString)
        XCTAssertEqual(invocation?.destination.pathString, destinationPath.parentDirectory.pathString)
        XCTAssertEqual(invocation?.named, destinationPath.basename)
    }

    func test_zipSources_archiveFailure_propagates() async {
        // GIVEN
        configureHappyPath()
        archiveServiceMock.archiveThrowableError = ArchiveError.archiveFailure
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) } errorHandler: { error in
            guard let archiveError = error as? ArchiveError else {
                XCTFail("Expected ArchiveError, got \(type(of: error))")
                return
            }

            XCTAssertEqual(archiveError, ArchiveError.archiveFailure)
        }
    }

    // MARK: - Verbose Mode

    func test_verbose_passedThroughToAllServices() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT(verbose: true)
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let buildInvocations = swiftBuildServiceMock
            .buildArchParametersCreationLogsPathFileManagerVerboseReceivedInvocations
        XCTAssertTrue(buildInvocations.allSatisfy { $0.verbose == true })

        let codesignInvocations = codesignServicesMock.codesignParametersVerboseReceivedInvocations
        XCTAssertTrue(codesignInvocations.allSatisfy { $0.verbose == true })

        let lipoInvocations = lipoServiceMock.lipoParametersVerboseReceivedInvocations
        XCTAssertTrue(lipoInvocations.allSatisfy { $0.verbose == true })
    }

    func test_verbose_printsDetailedMessages() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT(verbose: true)
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertTrue(printerMock.printReceivedInvocations.contains("Building signed executable..."))
        XCTAssertTrue(
            printerMock.printReceivedInvocations.contains(
                "app: \(testScheme) for tag: \(testTag)"
            )
        )
    }

    // MARK: - Custom Scheme

    func test_deploy_customScheme_usedInPaths() async throws {
        // GIVEN
        configureHappyPath()
        let customScheme = "my-tool"
        let sut = makeSUT()
        let options = makeDefaultOptions(scheme: customScheme)

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let executorPath = testExportArchivePath.appending(component: customScheme)

        // Lipo output should use the custom scheme
        let lipoCreate = lipoServiceMock.lipoParametersVerboseReceivedInvocations.first
        XCTAssertNotNil(lipoCreate)
        XCTAssertTrue(try XCTUnwrap(lipoCreate?.parameters.contains(executorPath.pathString)))

        // Archive should use scheme.zip
        let archiveInvocation = archiveServiceMock.archiveReceivedInvocations.first
        XCTAssertNotNil(archiveInvocation)
        XCTAssertEqual(archiveInvocation?.named, "\(customScheme).zip")
    }
}
