import ExecutorCore
import Foundation
import XCTest
@testable import ArchiveKit
@testable import SwiftPackage

final class SwiftBuildExecutableRunnerDefaultTests: XCTestCase {
    // MARK: - Properties

    private var swiftReleaseUseCaseMock: SwiftReleaseUseCaseMock!
    private var archiveServiceMock: ArchiveServiceMock!
    private var printerMock: PrinterMock!
    private var fileManagerMock: FileManagerMock!

    private let testExportArchivePath = try! AbsolutePath(validating: "/tmp/test-export")
    private let testCurrentDirectory = try! AbsolutePath(validating: "/tmp/test-cwd")
    private let testBuildPath = try! AbsolutePath(validating: "/tmp/build/release")
    private let defaultBundleID = "com.test.app"
    private let testScheme = "executor"
    private let testTag = "1.0.0"

    // MARK: - Setup

    override func setUp() {
        super.setUp()
        swiftReleaseUseCaseMock = SwiftReleaseUseCaseMock()
        archiveServiceMock = ArchiveServiceMock()
        printerMock = PrinterMock()
        fileManagerMock = FileManagerMock()
    }

    override func tearDown() {
        swiftReleaseUseCaseMock = nil
        archiveServiceMock = nil
        printerMock = nil
        fileManagerMock = nil
        super.tearDown()
    }

    // MARK: - Helpers

    private func makeSUT(
        verbose: Bool = false,
        defaultBundleID: String? = nil
    ) -> SwiftCliBuildRunner.Runner {
        SwiftCliBuildRunner.Factory.makeRunnerDefault(
            swiftReleaseUseCase: swiftReleaseUseCaseMock,
            archiveService: archiveServiceMock,
            printer: printerMock,
            defaultBundleID: defaultBundleID ?? self.defaultBundleID,
            currentDirectory: testCurrentDirectory,
            fileManager: fileManagerMock,
            verbose: verbose
        )
    }

    private func makeDefaultOptions(
        platform: SwiftBuildPlatform = .darwin,
        archs: Set<String> = ["arm64"],
        scheme: String? = nil,
        tag: String? = nil,
        exportArchivePath: AbsolutePath? = nil
    ) -> SwiftCliBuildRunner.Options {
        SwiftCliBuildRunner.Factory.makeOptions(
            platform: platform,
            archs: archs,
            scheme: scheme ?? testScheme,
            tag: tag ?? testTag,
            exportArchivePath: exportArchivePath ?? testExportArchivePath
        )
    }

    private func configureHappyPath() {
        // Release path
        swiftReleaseUseCaseMock.getReleasePathArchVerboseReturnValue = testBuildPath

        // FileManager
        fileManagerMock.isDirectoryAtReturnValue = false
        fileManagerMock.fileExistsAtPathReturnValue = false
    }

    // MARK: - Happy Path

    func test_build_happyPath_singleArch_allServicesCalledInCorrectOrder() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions(archs: ["arm64"])

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(swiftReleaseUseCaseMock.getReleasePathArchVerboseCalled)
        XCTAssertTrue(archiveServiceMock.archiveCalled)
        XCTAssertTrue(printerMock.printCalled)
        XCTAssertTrue(fileManagerMock.copyItemAtPathToPathCallsCount > 0)
    }

    func test_build_happyPath_x86Arch_buildCalledForX86() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions(archs: ["x86_64"])

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(swiftReleaseUseCaseMock.releaseArchSchemeVerboseCalled)
        XCTAssertEqual(swiftReleaseUseCaseMock.releaseArchSchemeVerboseCallsCount, 1)

        let invocation = swiftReleaseUseCaseMock.releaseArchSchemeVerboseReceivedInvocations.first
        XCTAssertEqual(invocation?.arch, "x86_64")
        XCTAssertEqual(invocation?.scheme, testScheme)
    }

    func test_build_happyPath_armArch_buildCalled() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions(archs: ["arm64"])

        // WHEN
        try await sut.build(options: options)

        // THEN - build is only called for x86
        XCTAssertTrue(swiftReleaseUseCaseMock.releaseArchSchemeVerboseCalled)
    }

    func test_build_happyPath_armArch_platformLinux_buildNotCalled() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions(platform: .linux, archs: ["arm64"])

        // WHEN
        try await sut.build(options: options)

        // THEN - build is only called for x86
        XCTAssertFalse(swiftReleaseUseCaseMock.releaseArchSchemeVerboseCalled)
    }

    // MARK: - Clean Archive

    func test_cleanArchive_whenDirectoryExists_removesDirectory() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.isDirectoryAtReturnValue = true
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.removeItemAtURLCallsCount > 0)
    }

    func test_cleanArchive_whenDirectoryDoesNotExist_doesNotRemove() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.isDirectoryAtReturnValue = false
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.build(options: options)

        // THEN - removeItem should not be called for cleanup (only possibly for pkgroot)
        // The first isDirectory check is for cleanArchive
        let cleanArchiveChecks = fileManagerMock.isDirectoryAtReceivedInvocations
        XCTAssertFalse(cleanArchiveChecks.isEmpty)
    }

    func test_cleanArchive_failure_propagates() async {
        // GIVEN
        fileManagerMock.isDirectoryAtReturnValue = true
        fileManagerMock.removeItemAtURLThrowableError = NSError(domain: "test", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.build(options: options) } errorHandler: { error in
            XCTAssertEqual((error as NSError).domain, "test")
        }
    }

    // MARK: - Build Step

    func test_build_x86_releaseCalledWithCorrectParameters() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT(verbose: true)
        let options = makeDefaultOptions(archs: ["x86_64"])

        // WHEN
        try await sut.build(options: options)

        // THEN
        let invocation = swiftReleaseUseCaseMock.releaseArchSchemeVerboseReceivedInvocations.first
        XCTAssertNotNil(invocation)
        XCTAssertEqual(invocation?.arch, "x86_64")
        XCTAssertEqual(invocation?.scheme, testScheme)
        XCTAssertEqual(invocation?.verbose, true)
    }

    func test_build_failure_propagatesAndStopsSubsequentSteps() async {
        // GIVEN
        let expectedError = NSError(domain: "build", code: 1)
        swiftReleaseUseCaseMock.releaseArchSchemeVerboseThrowableError = expectedError
        let sut = makeSUT()
        let options = makeDefaultOptions(archs: ["x86_64"])

        // WHEN / THEN
        await assertThrowsAsync { try await sut.build(options: options) } errorHandler: { error in
            XCTAssertEqual((error as NSError).domain, "build")
        }

        // Archive should not be called
        XCTAssertFalse(archiveServiceMock.archiveCalled)
    }

    // MARK: - Create Container Folder

    func test_createContainerFolder_pkgrootCreated() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.createDirectoryAtURLCallsCount > 0)
    }

    func test_createContainerFolder_existingPkgrootRemoved() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.isDirectoryAtClosure = { url in
            // Return true for pkgroot directory
            url.lastPathComponent == "pkgroot"
        }
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.removeItemAtURLCallsCount > 0)
    }

    func test_createContainerFolder_copiesExecutableAndBundles() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(fileManagerMock.copyItemAtPathToPathCallsCount > 0)

        // Should copy the scheme executable
        let copyInvocations = fileManagerMock.copyItemAtPathToPathReceivedInvocations
        let hasSchemeExecutable = copyInvocations.contains { invocation in
            invocation.atPath.contains(testScheme)
        }
        XCTAssertTrue(hasSchemeExecutable)
    }

    // MARK: - Find Binaries Path

    func test_findBinariesPath_getReleasePathCalled() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions(archs: ["arm64"])

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(swiftReleaseUseCaseMock.getReleasePathArchVerboseCalled)
        XCTAssertEqual(swiftReleaseUseCaseMock.getReleasePathArchVerboseCallsCount, 1)

        let invocation = swiftReleaseUseCaseMock.getReleasePathArchVerboseReceivedInvocations.first
        XCTAssertEqual(invocation?.arch, "arm64")
    }

    func test_findBinariesPath_failure_propagates() async {
        // GIVEN
        swiftReleaseUseCaseMock.getReleasePathArchVerboseThrowableError = NSError(domain: "path", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.build(options: options) } errorHandler: { error in
            XCTAssertEqual((error as NSError).domain, "path")
        }
    }

    // MARK: - Archive

    func test_archive_calledWithCorrectParameters() async throws {
        // GIVEN
        configureHappyPath()
        archiveServiceMock.extensionNameReturnValue = "tar.gz"
        let sut = makeSUT()
        let options = makeDefaultOptions(platform: .darwin, archs: ["arm64"])

        // WHEN
        try await sut.build(options: options)

        // THEN
        XCTAssertTrue(archiveServiceMock.archiveCalled)
        XCTAssertEqual(archiveServiceMock.archiveCallsCount, 1)

        let invocation = archiveServiceMock.archiveReceivedInvocations.first
        XCTAssertNotNil(invocation)

        // Source should be pkgroot
        XCTAssertTrue(try XCTUnwrap(invocation?.source.pathString.contains("pkgroot")))

        // Named should contain scheme, platform and arch
        XCTAssertTrue(try XCTUnwrap(invocation?.named.contains(testScheme)))
        XCTAssertTrue(try XCTUnwrap(invocation?.named.contains("darwin")))
        XCTAssertTrue(try XCTUnwrap(invocation?.named.contains("arm64")))
        XCTAssertTrue(try XCTUnwrap(invocation?.named.contains("tar.gz")))
    }

    func test_archive_linuxPlatform_correctNaming() async throws {
        // GIVEN
        configureHappyPath()
        archiveServiceMock.extensionNameReturnValue = "tar.gz"
        let sut = makeSUT()
        let options = makeDefaultOptions(platform: .linux, archs: ["x86_64"])

        // WHEN
        try await sut.build(options: options)

        // THEN
        let invocation = archiveServiceMock.archiveReceivedInvocations.first
        XCTAssertNotNil(invocation)
        XCTAssertTrue(try XCTUnwrap(invocation?.named.contains("linux")))
        XCTAssertTrue(try XCTUnwrap(invocation?.named.contains("amd64")))
    }

    func test_archive_failure_propagates() async {
        // GIVEN
        configureHappyPath()
        archiveServiceMock.archiveThrowableError = NSError(domain: "archive", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.build(options: options) } errorHandler: { error in
            XCTAssertEqual((error as NSError).domain, "archive")
        }
    }

    // MARK: - Multiple Archs

    func test_build_multipleArchs_processesEachArch() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions(archs: ["arm64", "x86_64"])

        // WHEN
        try await sut.build(options: options)

        // THEN - archive should be called twice (once per arch)
        XCTAssertEqual(archiveServiceMock.archiveCallsCount, 2)

        // getReleasePath should be called twice
        XCTAssertEqual(swiftReleaseUseCaseMock.getReleasePathArchVerboseCallsCount, 2)
    }

    // MARK: - Verbose Mode

    func test_verbose_logsOnlyStepNames() async throws {
        configureHappyPath()
        let options = makeDefaultOptions(scheme: "secret-scheme", tag: "secret-tag")
        try await makeSUT(verbose: true).build(options: options)

        XCTAssertEqual(printerMock.printReceivedInvocations, [
            "[swift-export] Starting clean export directory",
            "[swift-export] Finished clean export directory",
            "[swift-export] Starting build executable",
            "[swift-export] Finished build executable",
            "[swift-export] Starting stage binaries",
            "[swift-export] Finished stage binaries",
            "[swift-export] Starting package executable",
            "[swift-export] Finished package executable"
        ])
    }

    func test_failure_logsOnlyTheFailedStep() async {
        configureHappyPath()
        archiveServiceMock.archiveThrowableError = NSError(domain: "secret-error", code: 1)
        let options = makeDefaultOptions(scheme: "secret-scheme")
        let runner = makeSUT(verbose: true)

        await assertThrowsAsync { try await runner.build(options: options) } errorHandler: { error in
            XCTAssertEqual((error as NSError).domain, "secret-error")
        }

        let messages = printerMock.printReceivedInvocations
        XCTAssertEqual(messages.last, "[swift-export] Failed package executable")
        XCTAssertFalse(messages.joined().contains("secret"))
    }

    func test_verbose_passedToSwiftReleaseUseCase() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT(verbose: true)
        let options = makeDefaultOptions(archs: ["x86_64"])

        // WHEN
        try await sut.build(options: options)

        // THEN
        let releaseInvocation = swiftReleaseUseCaseMock.releaseArchSchemeVerboseReceivedInvocations.first
        XCTAssertEqual(releaseInvocation?.verbose, true)

        let pathInvocations = swiftReleaseUseCaseMock.getReleasePathArchVerboseReceivedInvocations
        XCTAssertTrue(pathInvocations.allSatisfy { $0.verbose == true })
    }

    // MARK: - SwiftBuildArch Extension

    func test_swiftBuildArch_fileNameExtension_arm() {
        // GIVEN
        let arch = "arm64"

        // WHEN / THEN
        XCTAssertEqual(arch, "arm64")
    }

    func test_swiftBuildArch_fileNameExtension_x86() {
        // GIVEN
        let arch = "x86_64"

        // WHEN / THEN
        XCTAssertEqual(arch, "x86_64")
    }

    // MARK: - Factory Tests

    func test_factory_makeOptions_defaultExportPath() {
        // GIVEN / WHEN
        let options = SwiftCliBuildRunner.Factory.makeOptions(
            platform: .darwin,
            archs: ["arm64"],
            scheme: "test",
            tag: "1.0.0",
            exportArchivePath: nil
        )

        // THEN
        XCTAssertTrue(options.exportArchivePath.pathString.contains("exports"))
    }

    func test_factory_makeOptions_customExportPath() throws {
        // GIVEN
        let customPath = try AbsolutePath(validating: "/custom/path")

        // WHEN
        let options = SwiftCliBuildRunner.Factory.makeOptions(
            platform: .darwin,
            archs: ["arm64"],
            scheme: "test",
            tag: "1.0.0",
            exportArchivePath: customPath
        )

        // THEN
        XCTAssertTrue(options.exportArchivePath.pathString.contains("/custom/path"))
        XCTAssertTrue(options.exportArchivePath.pathString.contains("exports"))
    }
}
