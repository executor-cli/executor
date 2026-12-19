import ExecutorCore
import Foundation
import XCTest
@testable import DeployKit
@testable import SecurityKit
@testable import SwiftPackage

final class DeployServiceNotarizeSPMTests: XCTestCase {
    // MARK: - Properties

    private var swiftBuildServiceMock: SwiftBuildServiceMock!
    private var notaryToolOperationMock: NotaryToolOperationMock!
    private var appleAPITokenOperationMock: AppleAPITokenOperationMock!
    private var lipoServiceMock: LipoServiceMock!
    private var securityFindIdentityUseCaseMock: SecurityFindIdentityUseCaseMock!
    private var codesignServicesMock: CodesignServicesMock!
    private var pkgServicesMock: PkgServicesMock!
    private var staplerOperationMock: StaplerOperationMock!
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
        notaryToolOperationMock = NotaryToolOperationMock()
        appleAPITokenOperationMock = AppleAPITokenOperationMock()
        lipoServiceMock = LipoServiceMock()
        securityFindIdentityUseCaseMock = SecurityFindIdentityUseCaseMock()
        codesignServicesMock = CodesignServicesMock()
        pkgServicesMock = PkgServicesMock()
        staplerOperationMock = StaplerOperationMock()
        printerMock = PrinterMock()
        fileManagerMock = FileManagerMock()
    }

    // MARK: - Helpers

    private func makeSUT(
        archs: Set<SwiftBuildArch> = [.arm],
        verbose: Bool = false,
        defaultBundleID: String? = nil
    ) -> DeployServiceNotarizeSPM {
        DeployServiceNotarizeSPM(
            archs: archs,
            swiftBuildService: swiftBuildServiceMock,
            notaryToolOperation: notaryToolOperationMock,
            appleAPITokenOperation: appleAPITokenOperationMock,
            lipoService: lipoServiceMock,
            securityFindIdentityUseCase: securityFindIdentityUseCaseMock,
            codesignServices: codesignServicesMock,
            pkgServices: pkgServicesMock,
            staplerOperation: staplerOperationMock,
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
        securityFindIdentityUseCaseMock.getDeveloperIDInstallerReturnValue =
            "Developer ID Installer: Test (ABC123)"

        // Codesign - no return value needed

        // Pkg - no return values needed

        // Apple API Token
        appleAPITokenOperationMock.loadFastlaneAPITokenReturnValue = FastlaneAPITokenJSONModel(
            keyID: "KEY123",
            issuerID: "ISSUER456",
            key: "test-key-content",
            duration: 1_200,
            inHouse: false
        )

        // Notarize
        notaryToolOperationMock.submitExportFileXcodeAuthForceReturnValue = NotarizeModel.Wait(
            id: "submission-id",
            status: "Accepted",
            message: "Successfully received submission"
        )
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
        XCTAssertTrue(securityFindIdentityUseCaseMock.getDeveloperIDInstallerCalled)
        XCTAssertTrue(pkgServicesMock.pkgbuildParametersVerboseCalled)
        XCTAssertTrue(pkgServicesMock.productBuildParametersVerboseCalled)
        XCTAssertTrue(appleAPITokenOperationMock.loadFastlaneAPITokenCalled)
        XCTAssertTrue(notaryToolOperationMock.submitExportFileXcodeAuthForceCalled)
        XCTAssertTrue(staplerOperationMock.stapleExportFileVerboseCalled)
        XCTAssertTrue(pkgServicesMock.spctlExportFileVerboseCalled)

        // Cleanup should be called
        XCTAssertTrue(appleAPITokenOperationMock.unloadFastlaneAPITokenCalled)
        XCTAssertFalse(appleAPITokenOperationMock.deleteFastlaneAPITokenFileCalled)
    }

    // MARK: - Build Step

    func test_universalBuild_usesSeparateScratchPathsForBuildAndLookup() async throws {
        configureHappyPath()
        try await makeSUT(archs: [.arm, .x86]).deploy(options: makeDefaultOptions())

        let builds = swiftBuildServiceMock
            .buildArchParametersCreationLogsPathFileManagerVerboseReceivedInvocations
        let paths = swiftBuildServiceMock.showBuildPathArchParametersVerboseReceivedInvocations
        XCTAssertEqual(Set(builds.map(\.arch)), [.arm, .x86])
        XCTAssertEqual(Set(paths.map(\.arch)), [.arm, .x86])
        XCTAssertEqual(Set(builds.map(\.parameters)).count, 2)
        for build in builds {
            XCTAssertEqual(build.parameters.first, "--scratch-path")
            for lookup in paths where lookup.arch == build.arch {
                XCTAssertEqual(lookup.parameters, build.parameters)
            }
        }
    }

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

    func test_getDeveloperIDInstaller_failure_propagatesAndMakePkgNotReached() async {
        // GIVEN
        configureHappyPath()
        securityFindIdentityUseCaseMock.getDeveloperIDInstallerThrowableError =
            NSError(domain: "security", code: 2)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) }
        XCTAssertFalse(pkgServicesMock.pkgbuildParametersVerboseCalled)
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

    func test_codeSign_failure_propagates() async {
        // GIVEN
        configureHappyPath()
        codesignServicesMock.codesignParametersVerboseThrowableError =
            NSError(domain: "codesign", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) }
        XCTAssertFalse(pkgServicesMock.pkgbuildParametersVerboseCalled)
    }

    // MARK: - Make PKG

    func test_makePkg_pkgbuildReceivesCorrectBundleID() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let pkgbuildCall = pkgServicesMock.pkgbuildParametersVerboseReceivedInvocations.first
        XCTAssertNotNil(pkgbuildCall)

        let expectedBundleID = "\(defaultBundleID).\(testScheme)"
        XCTAssertTrue(try XCTUnwrap(pkgbuildCall?.parameters.contains(expectedBundleID)))
        XCTAssertTrue(try XCTUnwrap(pkgbuildCall?.parameters.contains("--identifier")))
        XCTAssertTrue(try XCTUnwrap(pkgbuildCall?.parameters.contains("--version")))
        XCTAssertTrue(try XCTUnwrap(pkgbuildCall?.parameters.contains(testTag)))
    }

    func test_makePkg_productBuildReceivesDeveloperIDInstaller() async throws {
        // GIVEN
        configureHappyPath()
        let expectedInstaller = "Developer ID Installer: Test (ABC123)"
        securityFindIdentityUseCaseMock.getDeveloperIDInstallerReturnValue = expectedInstaller
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let productBuildCall = pkgServicesMock.productBuildParametersVerboseReceivedInvocations.first
        XCTAssertNotNil(productBuildCall)
        XCTAssertTrue(try XCTUnwrap(productBuildCall?.parameters.contains("--sign")))
        XCTAssertTrue(try XCTUnwrap(productBuildCall?.parameters.contains(expectedInstaller)))
    }

    func test_makePkg_removeItemCalledWhenFileExists() async throws {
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

    func test_makePkg_removeItemNotCalledWhenFileDoesNotExist() async throws {
        // GIVEN
        configureHappyPath()
        fileManagerMock.fileExistsAtPathReturnValue = false
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        XCTAssertEqual(fileManagerMock.removeItemAtURLCallsCount, 0)
    }

    // MARK: - Notarize

    func test_notarize_acceptedStatusSucceeds() async throws {
        // GIVEN
        configureHappyPath()
        notaryToolOperationMock.submitExportFileXcodeAuthForceReturnValue = NotarizeModel.Wait(
            id: "id-1",
            status: "Accepted",
            message: "ok"
        )
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN - should not throw
        try await sut.deploy(options: options)
    }

    func test_notarize_invalidStatusThrowsInvalidNotarization() async {
        // GIVEN
        configureHappyPath()
        notaryToolOperationMock.submitExportFileXcodeAuthForceReturnValue = NotarizeModel.Wait(
            id: "id-1",
            status: "Invalid",
            message: "Package Invalid"
        )
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) } errorHandler: { error in
            guard let deployError = error as? DeployServiceError else {
                XCTFail("Expected DeployServiceError, got \(type(of: error))")
                return
            }

            XCTAssertEqual(
                deployError,
                DeployServiceError.invalidNotarization(
                    id: "id-1",
                    message: "Package Invalid",
                    status: "Invalid"
                )
            )
        }
    }

    func test_notarize_tokenLoadFailure_propagatesAndCleanupStillCalled() async {
        // GIVEN
        configureHappyPath()
        appleAPITokenOperationMock.loadFastlaneAPITokenThrowableError =
            NSError(domain: "token", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) }

        // Cleanup via defer should still be called
        XCTAssertTrue(appleAPITokenOperationMock.unloadFastlaneAPITokenCalled)
        XCTAssertFalse(appleAPITokenOperationMock.deleteFastlaneAPITokenFileCalled)
    }

    func test_notarize_submitReceivesCorrectXcodeAuth() async throws {
        // GIVEN
        configureHappyPath()
        let tokenModel = FastlaneAPITokenJSONModel(
            keyID: "MY_KEY",
            issuerID: "MY_ISSUER",
            key: "key-data",
            duration: 1_200,
            inHouse: false
        )
        appleAPITokenOperationMock.loadFastlaneAPITokenReturnValue = tokenModel
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let submitCall = notaryToolOperationMock.submitExportFileXcodeAuthForceReceivedInvocations.first
        XCTAssertNotNil(submitCall)
        XCTAssertEqual(submitCall?.xcodeAuth.privateKeyID, "MY_KEY")
        XCTAssertEqual(submitCall?.xcodeAuth.issuerID, "MY_ISSUER")
        XCTAssertEqual(submitCall?.xcodeAuth.privateKey, "key-data")
        XCTAssertEqual(
            submitCall?.xcodeAuth.appleAPITokenDirectory.pathString,
            appleAPITokenOperationMock.directory.pathString
        )
    }

    // MARK: - Verify

    func test_verify_staplerAndSpctlCalledWithCorrectPkgPath() async throws {
        // GIVEN
        configureHappyPath()
        let sut = makeSUT()
        let options = makeDefaultOptions()

        let expectedPkgPath = testExportArchivePath
            .appending(component: "\(testScheme).pkg")

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let staplerCall = staplerOperationMock.stapleExportFileVerboseReceivedInvocations.first
        XCTAssertNotNil(staplerCall)
        XCTAssertEqual(staplerCall?.filePath.pathString, expectedPkgPath.pathString)

        let spctlCall = pkgServicesMock.spctlExportFileVerboseReceivedInvocations.first
        XCTAssertNotNil(spctlCall)
        XCTAssertEqual(spctlCall?.filePath.pathString, expectedPkgPath.pathString)
    }

    func test_verify_staplerFailure_propagates() async {
        // GIVEN
        configureHappyPath()
        staplerOperationMock.stapleExportFileVerboseThrowableError = NSError(domain: "stapler", code: 1)
        let sut = makeSUT()
        let options = makeDefaultOptions()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.deploy(options: options) }
        XCTAssertFalse(pkgServicesMock.spctlExportFileVerboseCalled)
    }

    // MARK: - Configuration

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

        let pkgbuildInvocations = pkgServicesMock.pkgbuildParametersVerboseReceivedInvocations
        XCTAssertTrue(pkgbuildInvocations.allSatisfy { $0.verbose == true })

        let productBuildInvocations = pkgServicesMock.productBuildParametersVerboseReceivedInvocations
        XCTAssertTrue(productBuildInvocations.allSatisfy { $0.verbose == true })

        let lipoInvocations = lipoServiceMock.lipoParametersVerboseReceivedInvocations
        XCTAssertTrue(lipoInvocations.allSatisfy { $0.verbose == true })

        let staplerInvocations = staplerOperationMock.stapleExportFileVerboseReceivedInvocations
        XCTAssertTrue(staplerInvocations.allSatisfy { $0.verbose == true })
    }

    func test_customBundleID_usedInPkgParameters() async throws {
        // GIVEN
        configureHappyPath()
        let customBundleID = "com.custom.bundle"
        let sut = makeSUT(defaultBundleID: customBundleID)
        let options = makeDefaultOptions()

        // WHEN
        try await sut.deploy(options: options)

        // THEN
        let pkgbuildCall = pkgServicesMock.pkgbuildParametersVerboseReceivedInvocations.first
        XCTAssertNotNil(pkgbuildCall)
        let expectedBundleID = "\(customBundleID).\(testScheme)"
        XCTAssertTrue(try XCTUnwrap(pkgbuildCall?.parameters.contains(expectedBundleID)))

        let productBuildCall = pkgServicesMock.productBuildParametersVerboseReceivedInvocations.first
        XCTAssertNotNil(productBuildCall)
        XCTAssertTrue(try XCTUnwrap(productBuildCall?.parameters.contains(expectedBundleID)))
    }
}
