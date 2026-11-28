import DestinationDevices
import Path
import XCTest
@testable import XcodeBuild

/// Integration tests for `XcodeBuildDocumentationRunnerArgumentsMultiPlatform`.
/// The struct uses `XcodeBuildRunnerConfigurator()` with real default dependencies,
/// so these tests verify the actual argument arrays that are produced.
///
/// Notes on platform choices:
/// - `build()` uses `isGeneric: .enable` → always produces `"generic/platform=<name>"` (no device lookup).
/// - `documentation()` uses `isGeneric: .disable` → `.macOS` is used here because macOS produces
///   `"platform=macOS"` without querying the simulator runtime, making the test reliable in CI.
final class XcodeBuildDocumentationRunnerArgumentsMultiPlatformTests: XCTestCase {
    // MARK: - Helpers

    private func makeSUT(verbose: Bool = false) -> XcodeBuildDocumentationRunnerArgumentsMultiPlatform {
        XcodeBuildDocumentationRunnerArgumentsMultiPlatform(verbose: verbose)
    }

    // MARK: - build()

    func test_build_includes_build_type() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("build"))
    }

    func test_build_includes_scheme() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-scheme"))
        XCTAssertTrue(result.args.contains("MyScheme"))
    }

    func test_build_includes_configuration() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", configuration: "Release")

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-configuration"))
        XCTAssertTrue(result.args.contains("Release"))
    }

    func test_build_includes_generic_platform_destination() async throws {
        // GIVEN – isGeneric: .enable → "generic/platform=<name>" without simulator lookup
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-destination"))
        XCTAssertTrue(result.args.contains("generic/platform=iOS"))
    }

    func test_build_includes_generic_destination_for_macos_platform() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.args.contains("generic/platform=macOS"))
    }

    func test_build_includes_disable_automatic_package_resolution() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-disableAutomaticPackageResolution"))
    }

    func test_build_includes_skip_macro_validation_when_enabled() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", skipMacroValidation: true)

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-skipMacroValidation"))
    }

    func test_build_omits_skip_macro_validation_when_disabled() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", skipMacroValidation: false)

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertFalse(result.args.contains("-skipMacroValidation"))
    }

    func test_build_includes_skip_package_plugin_validation_when_enabled() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", skipPackagePluginValidation: true)

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-skipPackagePluginValidation"))
    }

    func test_build_includes_scm_provider_system() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-scmProvider"))
        XCTAssertTrue(result.args.contains("system"))
    }

    func test_build_includes_enable_clining_when_set() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", enableClining: true)

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("clean"))
    }

    func test_build_omits_enable_clining_when_not_set() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", enableClining: false)

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertFalse(result.args.contains("clean"))
    }

    func test_build_includes_derived_data_path_when_set() async throws {
        // GIVEN
        let sut = makeSUT()
        let derivedData = try AbsolutePath(validating: "/tmp/derived")
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", derivedData: derivedData)

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertTrue(result.args.contains("-derivedDataPath"))
        XCTAssertTrue(result.args.contains(derivedData.pathString))
    }

    func test_build_returns_empty_environments_without_derived_data() async throws {
        // GIVEN – setOtherSwiftFlags is skipped when derivedData is nil → no env vars
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", derivedData: nil)

        // WHEN
        let result = try await sut.build(parameters: parameters, platform: .iOS)

        // THEN
        XCTAssertEqual(result.env, [:])
    }

    // MARK: - documentation()

    func test_documentation_includes_xcodebuild_prefix() async throws {
        // GIVEN – documentation() does NOT call reset(), so "xcodebuild" from the init stays
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("xcodebuild"))
    }

    func test_documentation_includes_docbuild_type() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("docbuild"))
    }

    func test_documentation_includes_scheme() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("-scheme"))
        XCTAssertTrue(result.contains("MyScheme"))
    }

    func test_documentation_includes_configuration() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", configuration: "Release")

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("-configuration"))
        XCTAssertTrue(result.contains("Release"))
    }

    func test_documentation_includes_macos_platform_destination() async throws {
        // GIVEN – macOS with isGeneric: .disable → "platform=macOS" without simulator lookup
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("-destination"))
        XCTAssertTrue(result.contains("platform=macOS"))
    }

    func test_documentation_includes_disable_automatic_package_resolution() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("-disableAutomaticPackageResolution"))
    }

    func test_documentation_includes_scm_provider_system() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme")

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("-scmProvider"))
        XCTAssertTrue(result.contains("system"))
    }

    func test_documentation_includes_skip_macro_validation_when_enabled() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", skipMacroValidation: true)

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("-skipMacroValidation"))
    }

    func test_documentation_omits_skip_macro_validation_when_disabled() async throws {
        // GIVEN
        let sut = makeSUT()
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", skipMacroValidation: false)

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertFalse(result.contains("-skipMacroValidation"))
    }

    func test_documentation_includes_derived_data_path_when_set() async throws {
        // GIVEN
        let sut = makeSUT()
        let derivedData = try AbsolutePath(validating: "/tmp/derived")
        let parameters = XcodeBuildParameters.fixture(scheme: "MyScheme", derivedData: derivedData)

        // WHEN
        let result = try await sut.documentation(parameters: parameters, platform: .macOS)

        // THEN
        XCTAssertTrue(result.contains("-derivedDataPath"))
        XCTAssertTrue(result.contains(derivedData.pathString))
    }
}
