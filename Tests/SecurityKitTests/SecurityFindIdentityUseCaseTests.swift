import XCTest
@testable import SecurityKit

final class SecurityFindIdentityUseCaseTests: XCTestCase {
    private var securityServicesMock: SecurityServicesMock!
    private var identitiesUseCaseMock: SecurityIdentitiesUseCaseMock!

    override func setUp() {
        super.setUp()
        securityServicesMock = SecurityServicesMock()
        identitiesUseCaseMock = SecurityIdentitiesUseCaseMock()
    }

    override func tearDown() {
        securityServicesMock = nil
        identitiesUseCaseMock = nil
        super.tearDown()
    }

    private func makeSUT(verbose: Bool = false) -> SecurityFindIdentityUseCaseDefault {
        SecurityFindIdentityUseCaseDefault(
            securityIdentitiesUseCase: identitiesUseCaseMock,
            securityServices: securityServicesMock,
            verbose: verbose
        )
    }

    // MARK: - getDeveloperIDInstaller

    func test_given_identity_with_developer_id_application_when_get_developer_id_installer_then_return_name(
    ) async throws {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "security output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = IdentityListing(matching: [
            Identity(index: 1, hash: "ABC123", name: "Developer ID Installer: John Doe (TEAM1234)")
        ])
        let sut = makeSUT()

        // WHEN
        let result = try await sut.getDeveloperIDInstaller()

        // THEN
        XCTAssertEqual(result, "Developer ID Installer: John Doe (TEAM1234)")
        XCTAssertTrue(securityServicesMock.findIdentityVerboseCalled)
        XCTAssertTrue(identitiesUseCaseMock.parseIdentitiesFromCalled)
    }

    func test_given_no_developer_id_application_when_get_developer_id_installer_then_throw_error() async {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "security output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = IdentityListing(matching: [
            Identity(index: 1, hash: "ABC123", name: "Apple Distribution: John Doe (TEAM1234)")
        ])
        let sut = makeSUT()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDeveloperIDInstaller() } errorHandler: { error in
            guard let error = error as? SecurityFindIdentityError else {
                XCTFail("Expected SecurityFindIdentityError")
                return
            }

            XCTAssertEqual(error, .notFoundDeveloperIDApplication)
        }
    }

    func test_given_security_service_throws_when_get_developer_id_installer_then_propagate_error() async {
        // GIVEN
        securityServicesMock.findIdentityVerboseThrowableError = TestError.serviceFailed
        let sut = makeSUT()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDeveloperIDInstaller() } errorHandler: { error in
            XCTAssertTrue(error is TestError)
        }
    }

    func test_given_verbose_when_get_developer_id_installer_then_pass_verbose_to_service() async throws {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = IdentityListing(matching: [
            Identity(index: 1, hash: "ABC123", name: "Developer ID Installer: John Doe (TEAM1234)")
        ])
        let sut = makeSUT(verbose: true)

        // WHEN
        _ = try await sut.getDeveloperIDInstaller()

        // THEN
        XCTAssertEqual(securityServicesMock.findIdentityVerboseReceivedVerbose, true)
    }

    // MARK: - getDeveloperIDApplication

    func test_given_identity_with_developer_id_installer_when_get_developer_id_application_then_return_name(
    ) async throws {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "security output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = IdentityListing(matching: [
            Identity(index: 1, hash: "ABC123", name: "Developer ID Application: John Doe (TEAM1234)")
        ])
        let sut = makeSUT()

        // WHEN
        let result = try await sut.getDeveloperIDApplication()

        // THEN
        XCTAssertEqual(result, "Developer ID Application: John Doe (TEAM1234)")
        XCTAssertTrue(securityServicesMock.findIdentityVerboseCalled)
        XCTAssertTrue(identitiesUseCaseMock.parseIdentitiesFromCalled)
    }

    func test_given_no_developer_id_installer_when_get_developer_id_application_then_throw_error() async {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "security output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = IdentityListing(matching: [
            Identity(index: 1, hash: "ABC123", name: "Apple Distribution: John Doe (TEAM1234)")
        ])
        let sut = makeSUT()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDeveloperIDApplication() } errorHandler: { error in
            guard let error = error as? SecurityFindIdentityError else {
                XCTFail("Expected SecurityFindIdentityError")
                return
            }

            XCTAssertEqual(error, .notFoundDeveloperIDInstaller)
        }
    }

    func test_given_security_service_throws_when_get_developer_id_application_then_propagate_error() async {
        // GIVEN
        securityServicesMock.findIdentityVerboseThrowableError = TestError.serviceFailed
        let sut = makeSUT()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDeveloperIDApplication() } errorHandler: { error in
            XCTAssertTrue(error is TestError)
        }
    }

    func test_given_verbose_when_get_developer_id_application_then_pass_verbose_to_service() async throws {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = IdentityListing(matching: [
            Identity(index: 1, hash: "ABC123", name: "Developer ID Application: John Doe (TEAM1234)")
        ])
        let sut = makeSUT(verbose: true)

        // WHEN
        _ = try await sut.getDeveloperIDApplication()

        // THEN
        XCTAssertEqual(securityServicesMock.findIdentityVerboseReceivedVerbose, true)
    }

    func test_given_multiple_identities_when_get_developer_id_application_then_return_first_match(
    ) async throws {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = IdentityListing(matching: [
            Identity(index: 1, hash: "ABC123", name: "Apple Distribution: Company (TEAM1)"),
            Identity(index: 2, hash: "DEF456", name: "Developer ID Application: Dev One (TEAM2)"),
            Identity(index: 3, hash: "GHI789", name: "Developer ID Installer: Dev Two (TEAM3)")
        ])
        let sut = makeSUT()

        // WHEN
        let result = try await sut.getDeveloperIDApplication()

        // THEN
        XCTAssertEqual(result, "Developer ID Application: Dev One (TEAM2)")
    }

    func test_given_empty_identities_when_get_developer_id_application_then_throw_error() async {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = .empty
        let sut = makeSUT()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDeveloperIDApplication() } errorHandler: { error in
            guard let error = error as? SecurityFindIdentityError else {
                XCTFail("Expected SecurityFindIdentityError")
                return
            }

            XCTAssertEqual(error, .notFoundDeveloperIDInstaller)
        }
    }

    func test_given_empty_identities_when_get_developer_id_installer_then_throw_error() async {
        // GIVEN
        securityServicesMock.findIdentityVerboseReturnValue = "output"
        identitiesUseCaseMock.parseIdentitiesFromReturnValue = .empty
        let sut = makeSUT()

        // WHEN / THEN
        await assertThrowsAsync { try await sut.getDeveloperIDInstaller() } errorHandler: { error in
            guard let error = error as? SecurityFindIdentityError else {
                XCTFail("Expected SecurityFindIdentityError")
                return
            }

            XCTAssertEqual(error, .notFoundDeveloperIDApplication)
        }
    }
}

private enum TestError: Error {
    case serviceFailed
}
