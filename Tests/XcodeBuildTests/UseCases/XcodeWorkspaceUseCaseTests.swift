import XCTest
@testable import XcodeBuild

class XcodeWorkspaceUseCaseTests: XCTestCase {
    var sut: XcodeWorkspaceUseCase!

    override func setUp() {
        super.setUp()
        sut = XcodeWorkspaceUseCaseFactory.default
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - mainPackageScheme

    func test_mainPackageScheme_returnsPackageScheme_whenExists() throws {
        let workspace = Workspace(
            name: "executor",
            schemes: [
                "CheckCI",
                "CodeCoverage",
                "DeployKit",
                "DestinationDevices",
                "executor",
                "executor-Package",
                "ExecutorCore",
                "Format",
                "GitCommandLine",
                "GitlabModel",
                "GitlabNetwork",
                "LinterKit",
                "SecurityKit",
                "SwiftPackage",
                "TestReport",
                "XcodeBuild",
                "XCResultKit"
            ]
        )

        let scheme = try sut.mainPackageScheme(in: workspace)

        XCTAssertEqual(scheme, "executor-Package")
    }

    func test_mainPackageScheme_throws_whenPackageSchemeNotExists() {
        let workspace = Workspace(
            name: "executor",
            schemes: ["CheckCI", "executor", "ExecutorCore"]
        )

        XCTAssertThrowsError(try sut.mainPackageScheme(in: workspace)) { error in
            XCTAssertEqual(error as? WorkspaceError, .noMainPackageScheme)
        }
    }

    // MARK: - mainScheme

    func test_mainScheme_returnsScheme_whenExists() throws {
        let workspace = Workspace(
            name: "executor",
            schemes: [
                "CheckCI",
                "CodeCoverage",
                "DeployKit",
                "DestinationDevices",
                "executor",
                "executor-Package",
                "ExecutorCore",
                "Format",
                "GitCommandLine",
                "GitlabModel",
                "GitlabNetwork",
                "LinterKit",
                "SecurityKit",
                "SwiftPackage",
                "TestReport",
                "XcodeBuild",
                "XCResultKit"
            ]
        )

        let scheme = try sut.mainScheme(in: workspace)

        XCTAssertEqual(scheme, "executor")
    }

    func test_mainScheme_returnsScheme_inMonoLibrary() throws {
        let workspace = Workspace(name: "design-system-kit", schemes: ["design-system-kit"])

        let scheme = try sut.mainScheme(in: workspace)

        XCTAssertEqual(scheme, "design-system-kit")
    }

    func test_mainScheme_throws_whenSchemeNotExists() {
        let workspace = Workspace(
            name: "executor",
            schemes: ["CheckCI", "ExecutorCore"]
        )

        XCTAssertThrowsError(try sut.mainScheme(in: workspace)) { error in
            XCTAssertEqual(error as? WorkspaceError, .noMainScheme)
        }
    }

    // MARK: - scheme

    func test_scheme_returnsPackageScheme_whenBothExist() throws {
        let workspace = Workspace(
            name: "executor",
            schemes: ["executor", "executor-Package"]
        )

        let scheme = try sut.scheme(in: workspace)

        XCTAssertEqual(scheme, "executor-Package")
    }

    func test_scheme_returnsMainScheme_whenOnlyMainSchemeExists() throws {
        let workspace = Workspace(
            name: "executor",
            schemes: ["executor", "CheckCI"]
        )

        let scheme = try sut.scheme(in: workspace)

        XCTAssertEqual(scheme, "executor")
    }

    func test_scheme_throws_whenNoMatchingSchemeExists() {
        let workspace = Workspace(
            name: "executor",
            schemes: ["CheckCI", "ExecutorCore"]
        )

        XCTAssertThrowsError(try sut.scheme(in: workspace)) { error in
            XCTAssertEqual(error as? WorkspaceError, .noScheme)
        }
    }
}
