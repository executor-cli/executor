import DestinationDevices
import Path
import XCTest
@testable import XcodeBuild

final class XcodeBuildRunnerConfiguratorTests: XCTestCase {
    private let defaultExpected = [
        "xcodebuild"
    ]

    func test_set_type() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try configurator.setType(.test)
            .build()

        // THEN
        let expected = defaultExpected + [
            XcodeBuildType.test.rawValue
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_enable_clining() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(enableClining: true)
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try configurator.setEnableClining(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + [
            "clean"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_disable_clining() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(enableClining: false)
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try configurator.setEnableClining(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_set_project_path_when_its_xcproj() throws {
        // GIVEN
        let path = try AbsolutePath(validating: "/path/to/project.xcodeproj")
        let projectPath = ProjectPath.project(path)
        let parameters = XcodeBuildParameters.fixture(
            projectPath: projectPath
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try configurator.setProjectPath(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + projectPath.arguments

        XCTAssertEqual(result, expected)
    }

    func test_set_project_path_when_it_is_nil() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            projectPath: nil
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try configurator.setProjectPath(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_scheme() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            scheme: "executor"
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setScheme(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-scheme",
            "executor"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_scheme_when_it_is_nil() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture()
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setScheme(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_main_package_scheme() async throws {
        // GIVEN
        let xcodeSchemes = XcodeSchemesMock()
        xcodeSchemes.allVerboseReturnValue = .fixture(
            name: "executor",
            schemes: ["executor", "executor-Package"]
        )
        let parameters = XcodeBuildParameters.fixture(
            scheme: nil
        )
        let xcodeWorkspaceUseCase = XcodeWorkspaceUseCaseMock()
        xcodeWorkspaceUseCase.mainPackageSchemeInReturnValue = "executor-Package"

        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: xcodeSchemes,
            xcodeWorkspaceUseCase: xcodeWorkspaceUseCase
        )

        // WHEN

        let result = try await configurator.setMainPackageScheme(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-scheme",
            "executor-Package"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_main_package_scheme_when_already_have_scheme() async throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            scheme: "executor"
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setMainPackageScheme(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + ["-scheme", "executor"]

        XCTAssertEqual(result, expected)
    }

    func test_set_main_scheme() async throws {
        // GIVEN
        let xcodeSchemes = XcodeSchemesMock()
        xcodeSchemes.allVerboseReturnValue = .fixture(
            name: "executor",
            schemes: ["executor"]
        )
        let parameters = XcodeBuildParameters.fixture(
            scheme: nil
        )
        let xcodeWorkspaceUseCase = XcodeWorkspaceUseCaseMock()
        xcodeWorkspaceUseCase.mainSchemeInReturnValue = "executor"

        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: xcodeSchemes,
            xcodeWorkspaceUseCase: xcodeWorkspaceUseCase
        )

        // WHEN

        let result = try await configurator.setMainScheme(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-scheme",
            "executor"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_automatic_scheme_detection_when_we_have_multiple_packages() async throws {
        // GIVEN
        let xcodeSchemes = XcodeSchemesMock()
        xcodeSchemes.allVerboseReturnValue = .fixture(
            name: "executor",
            schemes: ["executor", "executor-Package", "ExecutorCore"]
        )
        let parameters = XcodeBuildParameters.fixture(
            scheme: nil
        )
        let xcodeWorkspaceUseCase = XcodeWorkspaceUseCaseMock()
        xcodeWorkspaceUseCase.schemeInReturnValue = "executor-Package"

        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: xcodeSchemes,
            xcodeWorkspaceUseCase: xcodeWorkspaceUseCase
        )

        // WHEN

        let result = try await configurator.setSchemeAutomatically(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-scheme",
            "executor-Package"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_automatic_scheme_detection_when_we_have_only_one_package() async throws {
        // GIVEN
        let xcodeSchemes = XcodeSchemesMock()
        xcodeSchemes.allVerboseReturnValue = .fixture(
            name: "executor",
            schemes: ["executor"]
        )
        let parameters = XcodeBuildParameters.fixture(
            scheme: nil
        )
        let xcodeWorkspaceUseCase = XcodeWorkspaceUseCaseMock()
        xcodeWorkspaceUseCase.schemeInReturnValue = "executor"

        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: xcodeSchemes,
            xcodeWorkspaceUseCase: xcodeWorkspaceUseCase
        )

        // WHEN

        let result = try await configurator.setSchemeAutomatically(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-scheme",
            "executor"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_automatic_scheme_detection_when_we_already_have_schema_seted() async throws {
        // GIVEN
        let xcodeSchemes = XcodeSchemesMock()
        xcodeSchemes.allVerboseReturnValue = .fixture(
            name: "executor",
            schemes: ["executor"]
        )
        let parameters = XcodeBuildParameters.fixture(
            scheme: "executor"
        )

        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: xcodeSchemes
        )

        // WHEN

        let result = try await configurator.setSchemeAutomatically(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-scheme",
            "executor"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_main_scheme_when_we_already_have_a_scheme() async throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            scheme: "executor"
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setMainScheme(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + ["-scheme", "executor"]

        XCTAssertEqual(result, expected)
    }

    func test_set_platform_using_parameters_deprecated() async throws {
        // GIVEN
        let platform: Platform = .iOS
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = "id=\(uuid)"
        let parameters = XcodeBuildParameters.fixture(
            platforms: [platform]
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatform(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-destination",
            "id=\(uuid)"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_platform_macOS_using_parameters_deprecated() async throws {
        // GIVEN
        let platform: Platform = .macOS
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = "platform=macOS"
        let parameters = XcodeBuildParameters.fixture(
            platforms: [platform]
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatform(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-destination",
            "platform=macOS"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_configuration() throws {
        // GIVEN
        let configuration = "Release"
        let parameters = XcodeBuildParameters.fixture(
            configuration: configuration
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setConfiguration(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-configuration",
            configuration
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_configuration_given_empty_configuration() throws {
        // GIVEN
        let configuration = ""
        let parameters = XcodeBuildParameters.fixture(
            configuration: configuration
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setConfiguration(parameters: parameters)
            .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_is_for_testing() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            enableCodeCoverage: true
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.isForTesting(
            forType: .test,
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-enableCodeCoverage",
            "YES"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_is_for_testing_when_not_need_coverage() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            enableCodeCoverage: false
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.isForTesting(
            forType: .test,
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-enableCodeCoverage",
            "NO"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_is_for_testing_when_is_not_testing_build() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            enableCodeCoverage: true
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.isForTesting(
            forType: .build,
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_skip_package_plugin_validation() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture()
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.skipPackagePluginValidation(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-skipPackagePluginValidation"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_do_not_skip_package_plugin_validation() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            skipPackagePluginValidation: false
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.skipPackagePluginValidation(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_skip_macro_validation() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture()
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.skipMacroValidation(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-skipMacroValidation"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_do_not_skip_macro_validation() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            skipMacroValidation: false
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.skipMacroValidation(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_argument() throws {
        // GIVEN
        let arguments = ["argument1=value1", "argument2=value2"]
        let parameters = XcodeBuildParameters.fixture(
            arguments: arguments
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setArguments(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + arguments

        XCTAssertEqual(result, expected)
    }

    func test_set_argument_when_it_is_empty() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            arguments: []
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setArguments(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_derived_data() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/path/to/DerivedData")
        let parameters = XcodeBuildParameters.fixture(
            derivedData: derivedData
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setDerivedData(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-derivedDataPath",
            derivedData.pathString
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_derived_data_when_it_is_nil() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            derivedData: nil
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setDerivedData(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_xcode_summary() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/path/to/DerivedData")
        let xcodeSummary = try AbsolutePath(validating: "/path/to/DerivedData/xcode_summary.xcresult")
        let parameters = XcodeBuildParameters.fixture(
            derivedData: derivedData,
            enableXcodeSummary: true
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setXcodeSummary(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected + [
            "-resultBundlePath",
            xcodeSummary.pathString
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_xcode_summary_when_it_is_enabled() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/path/to/DerivedData")
        let parameters = XcodeBuildParameters.fixture(
            derivedData: derivedData,
            enableXcodeSummary: false
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setXcodeSummary(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_xcode_summary_when_derived_is_nil() throws {
        // GIVEN
        let parameters = XcodeBuildParameters.fixture(
            derivedData: nil,
            enableXcodeSummary: true
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setXcodeSummary(
            parameters: parameters
        )
        .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_automatic_package_resolution_when_is_disabled() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setAutomaticPackageResolution(.enable)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-disableAutomaticPackageResolution"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_automatic_package_resolution_when_is_enabled() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setAutomaticPackageResolution(.disable)
            .build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    func test_set_scm_provider_is_system() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setSCMProvider(.system)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-scmProvider",
            "system"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_scm_provider_is_xcode() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // GIVEN

        let result = try configurator.setSCMProvider(.xcode)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-scmProvider",
            "xcode"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_platform() async throws {
        // GIVEN
        let platform: Platform = .iOS
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = "id=\(uuid)"
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatform(platform)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-destination",
            "id=\(uuid)"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_platforms() async throws {
        // GIVEN
        let platforms: Set<Platform> = [.iOS, .macOS]
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericClosure = { platform, _ in
            switch platform {
            case .macOS: "platform=macOS"
            case .iOS: "id=\(uuid)"
            default: ""
            }
        }
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatforms(platforms)
            .build()

        // THEN
        XCTAssertTrue(result.contains(where: { $0 == "id=\(uuid)" }))
        XCTAssertTrue(result.contains(where: { $0 == "platform=macOS" }))
    }

    func test_set_platform_for_macos() async throws {
        // GIVEN
        let platform: Platform = .macOS
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = "platform=macOS"
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatform(platform)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-destination",
            "platform=macOS"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_setOtherSwiftFlags_for_macOS() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/path/to/DerivedData")
        let platform: Platform = .macOS
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = uuid
        let parameters = XcodeBuildParameters.fixture(
            platforms: [.iOS, platform],
            derivedData: derivedData
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock(),
            fileManager: CreateFolderServiceMock()
        )

        // WHEN

        let result = try configurator.setOtherSwiftFlags(
            forPlatform: platform,
            derivedData: parameters.derivedData
        ).build()

        // THEN
        let expected = defaultExpected + [
            "OTHER_SWIFT_FLAGS=-emit-symbol-graph -emit-symbol-graph-dir /path/to/DerivedData/symbol-graphs/macos -emit-extension-block-symbols"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_setOtherSwiftFlags_for_macOS_with_internal_flag() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/path/to/DerivedData")
        let platform: Platform = .macOS
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = uuid
        let parameters = XcodeBuildParameters.fixture(
            platforms: [.iOS, platform],
            derivedData: derivedData
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock(),
            fileManager: CreateFolderServiceMock()
        )

        // WHEN

        let result = try configurator.setOtherSwiftFlags(
            forPlatform: platform,
            derivedData: parameters.derivedData,
            enableInternalAccessLevel: .enable
        ).build()

        // THEN
        let expected = defaultExpected + [
            "OTHER_SWIFT_FLAGS=-emit-symbol-graph -emit-symbol-graph-dir /path/to/DerivedData/symbol-graphs/macos -emit-extension-block-symbols -symbol-graph-minimum-access-level internal"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_setOtherSwiftFlags_for_iOS() throws {
        // GIVEN
        let derivedData = try AbsolutePath(validating: "/path/to/DerivedData")
        let platform: Platform = .iOS
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = "platform=macOS"
        let parameters = XcodeBuildParameters.fixture(
            platforms: [.iOS, platform],
            derivedData: derivedData
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock(),
            fileManager: CreateFolderServiceMock()
        )

        // WHEN

        let result = try configurator.setOtherSwiftFlags(
            forPlatform: platform,
            derivedData: parameters.derivedData
        ).build()

        // THEN
        let expected = defaultExpected + [
            "OTHER_SWIFT_FLAGS=-emit-symbol-graph -emit-symbol-graph-dir /path/to/DerivedData/symbol-graphs/ios -emit-extension-block-symbols"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_setOtherSwiftFlags_without_derived_data() throws {
        // GIVEN
        let platform: Platform = .macOS
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformIsGenericReturnValue = uuid
        let parameters = XcodeBuildParameters.fixture(
            platforms: [.iOS, platform]
        )
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try configurator.setOtherSwiftFlags(
            forPlatform: platform,
            derivedData: parameters.derivedData
        ).build()

        // THEN
        let expected = defaultExpected

        XCTAssertEqual(result, expected)
    }

    // MARK: Initializer

    func test_initializer_with_verbose() throws {
        // GIVEN
        let verbose = true

        // WHEN

        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock(),
            verbose: verbose
        )
        let result = try configurator.build()

        // THEN
        let expected = defaultExpected + [
            "-verbose"
        ]
        XCTAssertEqual(result, expected)
    }

    // MARK: Test verbose

    func test_set_verbose_when_initiliazer_is_alleready_verbose() throws {
        // GIVEN
        let verbose = true
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock(),
            verbose: verbose
        )

        // WHEN
        let result = try configurator
            .setVerbose(verbose)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-verbose"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_verbose_false_when_initiliazer_is_alleready_verbose() throws {
        // GIVEN
        let verbose = false
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock(),
            verbose: true
        )

        // WHEN
        let result = try configurator
            .setVerbose(verbose)
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_set_verbose_when_initiliazer_is_not_alleready_verbose() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setVerbose(true)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-verbose"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_verbose_false_when_initiliazer_is_not_alleready_verbose() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setVerbose(false)
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_set_archive_path_for_iOS() throws {
        // GIVEN
        let scheme = "TestApp"
        let platform = Platform.iOS
        let archivePath = try AbsolutePath(validating: "/path/to/archive")
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setArchivePath(
                usingName: scheme,
                archivePath: archivePath,
                destination: platform
            )
            .build()

        // THEN
        let expected = defaultExpected + [
            "-archivePath",
            "/path/to/archive/TestApp_iOS.xcarchive"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_archive_path_for_macOS() throws {
        // GIVEN
        let scheme = "TestApp"
        let platform = Platform.macOS
        let archivePath = try AbsolutePath(validating: "/path/to/archive")
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setArchivePath(
                usingName: scheme,
                archivePath: archivePath,
                destination: platform
            )
            .build()

        // THEN
        let expected = defaultExpected + [
            "-archivePath",
            "/path/to/archive/TestApp_macOS.xcarchive"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_archive_path_when_archive_path_is_nil() throws {
        // GIVEN
        let scheme = "TestApp"
        let platform = Platform.macOS
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setArchivePath(
                usingName: scheme,
                archivePath: nil,
                destination: platform
            )
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_set_show_build_timing_summary() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setShowBuildTimingSummary(.enable)
            .build()

        // THEN
        let expected = defaultExpected + ["-showBuildTimingSummary"]
        XCTAssertEqual(result, expected)
    }

    func test_set_show_build_timing_summary_when_is_disabled() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setShowBuildTimingSummary(.disable)
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_setAllowProvisioningUpdates() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setAllowProvisioningUpdates(true)
            .build()

        // THEN
        let expected = defaultExpected + ["-allowProvisioningUpdates"]
        XCTAssertEqual(result, expected)
    }

    func test_setAllowProvisioningUpdates_when_is_disabled() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setAllowProvisioningUpdates(false)
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_set_export_option_plist() throws {
        // GIVEN
        let exportOptionsPlistPath = try AbsolutePath(validating: "/test/fixtures/exportOptions.plist")

        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setExportOptionsPlist(exportOptionsPlistPath)
            .build()

        // THEN
        let expected = defaultExpected + [
            "-exportOptionsPlist",
            "/test/fixtures/exportOptions.plist"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_export_option_plist_when_is_nil() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setExportOptionsPlist(nil)
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_set_export_path() throws {
        // GIVEN
        let exportPath = try AbsolutePath(validating: "/path/to/export_path")
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setExportPath(
                exportPath,
                destination: nil
            )
            .build()

        // THEN
        let expected = defaultExpected + [
            "-exportPath",
            "/path/to/export_path"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_export_path_for_iOS() throws {
        // GIVEN
        let destination = Platform.iOS
        let exportPath = try AbsolutePath(validating: "/path/to/export_path")
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setExportPath(
                exportPath,
                destination: destination
            )
            .build()

        // THEN
        let expected = defaultExpected + [
            "-exportPath",
            "/path/to/export_path/iOS"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_export_path_for_macOS() throws {
        // GIVEN
        let destination = Platform.macOS
        let exportPath = try AbsolutePath(validating: "/path/to/export_path")
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setExportPath(
                exportPath,
                destination: destination
            )
            .build()

        // THEN
        let expected = defaultExpected + [
            "-exportPath",
            "/path/to/export_path/macOS"
        ]
        XCTAssertEqual(result, expected)
    }

    func test_set_export_path_when_archive_path_is_nil() throws {
        // GIVEN
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: PlatformDestinationUseCaseMock(),
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN
        let result = try configurator
            .setExportPath(nil)
            .build()

        // THEN
        let expected = defaultExpected
        XCTAssertEqual(result, expected)
    }

    func test_set_platform_specification() async throws {
        // GIVEN
        let platform: Platform = .iOS
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformDeviceNameRuntimeNameReturnValue = "id=\(uuid)"
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatformSpecifications([
            XcodePlatformSpecification(platform: platform, deviceName: "iPhone 17", runtimeName: "iOS 26.1")
        ])
        .build()

        // THEN
        let expected = defaultExpected + [
            "-destination",
            "id=\(uuid)"
        ]

        XCTAssertEqual(result, expected)
    }

    func test_set_platforms_specifications() async throws {
        // GIVEN
        let uuid = UUID().uuidString
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformDeviceNameRuntimeNameClosure = { platform, _, _ in
            switch platform {
            case .macOS: "platform=macOS"
            case .iOS: "id=\(uuid)"
            default: ""
            }
        }
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatformSpecifications([
            XcodePlatformSpecification(platform: .iOS, deviceName: "iPhone 17", runtimeName: "iOS 26.1"),
            XcodePlatformSpecification(platform: .macOS, deviceName: "MacBook Pro", runtimeName: "26.1")
        ])
        .build()

        // THEN
        XCTAssertTrue(result.contains(where: { $0 == "id=\(uuid)" }))
        XCTAssertTrue(result.contains(where: { $0 == "platform=macOS" }))
    }

    func test_set_platform_for_macos_specification() async throws {
        // GIVEN
        let platform: Platform = .macOS
        let platformDestinationUseCase = PlatformDestinationUseCaseMock()
        platformDestinationUseCase.destinationForPlatformDeviceNameRuntimeNameReturnValue = "platform=macOS"
        let configurator = XcodeBuildRunnerConfigurator(
            arguments: [],
            platformDestinationUseCase: platformDestinationUseCase,
            xcodeSchemes: XcodeSchemesMock()
        )

        // WHEN

        let result = try await configurator.setPlatformSpecifications([
            XcodePlatformSpecification(platform: platform, deviceName: "MacBook Pro", runtimeName: "26.1")
        ])
        .build()

        // THEN
        let expected = defaultExpected + [
            "-destination",
            "platform=macOS"
        ]

        XCTAssertEqual(result, expected)
    }
}
