import Path
import Testing
@testable import XcodeBuild

struct ArchiveSigningTests {
    @Test
    func archivePinsCodesignToTheRequestedKeychain() throws {
        let path = try AbsolutePath(validating: "/tmp/Build Keys/release.keychain-db")
        let arguments = try XcodeBuildRunnerConfigurator()
            .setType(.archive)
            .setSigningKeychain(path)
            .build()

        #expect(arguments == [
            "xcodebuild", "archive",
            "OTHER_CODE_SIGN_FLAGS=$(inherited) --keychain \"/tmp/Build Keys/release.keychain-db\""
        ])
    }

    @Test
    func archiveWithoutKeychainKeepsDefaultSigningFlags() throws {
        let arguments = try XcodeBuildRunnerConfigurator()
            .setType(.archive)
            .setSigningKeychain(nil)
            .build()

        #expect(arguments == ["xcodebuild", "archive"])
    }

    @Test(arguments: [true, false])
    func archiveOwnsSigningFlagsRegardlessOfModifierOrder(_ useKeychain: Bool) throws {
        let path = try AbsolutePath(validating: "/tmp/Build Keys/release.keychain-db")
        let parameters = XcodeBuildParameters.fixture(
            scheme: "CalculatorApp",
            enableClining: true,
            derivedData: .temporary,
            arguments: [
                "OTHER_CODE_SIGN_FLAGS=--force",
                " OTHER_CODE_SIGN_FLAGS += --timestamp",
                "OTHER_CODE_SIGN_FLAGS[sdk=iphoneos*]=--keychain wrong",
                "OTHER_SWIFT_FLAGS=-DTEST",
                "OTHER_CODE_SIGN_FLAGS_EXTRA=keep"
            ]
        )
        let configurator = XcodeBuildRunnerConfigurator(arguments: ["OTHER_CODE_SIGN_FLAGS=early"])
            .setEnableClining(parameters: parameters)
            .setType(.archive)
            .setScheme(parameters: parameters)
            .setDerivedData(parameters: parameters)
            .setSigningKeychain(useKeychain ? path : nil)
            .setArguments(parameters: parameters)
            .setArchivePath(usingName: "CalculatorApp", archivePath: .temporary, destination: .iOS)
            .setShowBuildTimingSummary(.enable)
            .skipMacroValidation(parameters: parameters)
            .skipPackagePluginValidation(parameters: parameters)
            .setVerbose(true)
            .setKey("OTHER_CODE_SIGN_FLAGS=late")

        let result = try configurator.build()
        let settings = result.filter { $0.contains("OTHER_CODE_SIGN_FLAGS") }
        var expected = ["OTHER_CODE_SIGN_FLAGS_EXTRA=keep"]
        if useKeychain {
            expected
                .append(
                    "OTHER_CODE_SIGN_FLAGS=$(inherited) --keychain \"/tmp/Build Keys/release.keychain-db\""
                )
        }
        #expect(settings == expected)
        #expect(result.contains("OTHER_SWIFT_FLAGS=-DTEST"))
        #expect(try configurator.build() == result)
    }

    @Test
    func replacingClearingAndResettingKeychainNeverLeaksFlags() throws {
        let path = try AbsolutePath(validating: "/tmp/release.keychain-db")
        let configurator = XcodeBuildRunnerConfigurator()
            .setType(.archive)
            .setSigningKeychain(.temporary)
            .setSigningKeychain(path)
        #expect(try configurator.build() == [
            "xcodebuild", "archive",
            "OTHER_CODE_SIGN_FLAGS=$(inherited) --keychain \"/tmp/release.keychain-db\""
        ])
        #expect(try configurator.setSigningKeychain(nil).build() == ["xcodebuild", "archive"])
        #expect(try configurator.setSigningKeychain(path).reset().setType(.archive).build() == ["archive"])
    }

    @Test
    func nonArchiveCommandsKeepCallerSettings() throws {
        let parameters = XcodeBuildParameters.fixture(arguments: ["OTHER_CODE_SIGN_FLAGS=--timestamp"])
        let result = try XcodeBuildRunnerConfigurator()
            .setType(.test)
            .setArguments(parameters: parameters)
            .build()
        #expect(result == ["xcodebuild", "test", "OTHER_CODE_SIGN_FLAGS=--timestamp"])
    }
}
