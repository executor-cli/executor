import XCTest
@testable import XcodeBuild // Replace with the name of your module

class WorkspaceTests: XCTestCase {
    /// Test init with a true value
    func test_getMainPackageScheme() throws {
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

        let scheme = try workspace.mainPackageScheme()

        XCTAssertEqual(
            scheme,
            "executor-Package"
        )
    }

    func test_getMainScheme() throws {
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

        let scheme = try workspace.mainScheme()

        XCTAssertEqual(
            scheme,
            "executor"
        )
    }

    func test_getMainScheme_in_mono_library() throws {
        let workspace = Workspace(name: "design-system-kit", schemes: ["design-system-kit"])

        let scheme = try workspace.mainScheme()

        XCTAssertEqual(
            scheme,
            "design-system-kit"
        )
    }
}
