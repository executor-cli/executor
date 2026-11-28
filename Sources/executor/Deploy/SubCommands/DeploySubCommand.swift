import ArchiveKit
import ArgumentParser
import DeployKit
import DestinationDevices
import ExecutorCore
import Foundation
import LoggingKitWrapper
import SecurityKit
import SwiftPackage
import XcodeBuild

// API Get build-number
// /Users/amine/Developer/workspace/executor/.build/arm64-apple-macosx/debug/executor deploy new-version "339"
// /Users/amine/Developer/workspace/executor/.build/arm64-apple-macosx/debug/executor deploy
// /new-marketing-version "1.3.0"
// executor xcodebuild archive --scheme "Markpage-(iOS)" --platform iOS --archive-path archive
// --export-archive-path archive
// executor xcodebuild exportArchive  --scheme "Markpage-(iOS)" --platform iOS --archive-path archive
// --export-archive-path archive/Markpage-\(iOS\)_iOS.xcarchive --export-options-plist
// $(pwd)/scripts/ci/exports-options/ios/export_options.plist
// xcrun altool altool --upload-app -f archive/Markpages.ipa -t ios --apiKey 3BBRXH4N5N --apiIssuer
// "69a6de75-1985-47e3-e053-5b8c7c11a4d1" --show-progress -progress-bar-width 100
// Set changelog + info
// Upload to release

enum Deploy {
    struct Options: ParsableArguments {
        @Option(
            help: """
            The scheme.
            You can use this cli to know what is your scheme `xcodebuild -list -json`.
            """
        )
        var scheme: String

        @Option(
            help: """
            The devices type, default is iOS.
            You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept device array.
            """
        )
        var platform: Platform = .iOS

        @Option(
            help: """
            The archive path
            """,
            completion: .directory,
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var archivePath: AbsolutePath?

        @Option(
            help: """
            The export archive path
            """,
            completion: .directory,
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var exportArchivePath: AbsolutePath?

        @Option(
            help: """
            The export options plist file
            """,
            completion: .file(extensions: ["plist"]),
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var exportOptionsPlist: AbsolutePath?

        @OptionGroup(
            title: "The sentry options",
            visibility: .default
        )
        var sentryOptions: Sentry.SentryOptions

        @Flag(
            help: """
            The enableClining
            """
        )
        var enableClining: Bool = false

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false
    }

    struct OptionsSPM: ParsableArguments {
        @Option(
            help: """
            The scheme.
            You can use this cli to know what is your scheme `xcodebuild -list -json`.
            """
        )
        var scheme: String

        @Option(
            help: """
            The export archive path
            """,
            completion: .directory,
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var exportArchivePath: AbsolutePath?

        @Flag(
            help: """
            The enableClining
            """
        )
        var enableClining: Bool = false

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false

        @Option(
            help: """
            The destination arch option. The default value is "arm" and "x86", all the arch use 64 bites
            """
        )
        var archs: [SwiftBuildArch] = [.arm, .x86]
    }

    struct Run: AsyncParsableCommand {
        @Argument(
            help: "The build number to deploy. This value is used to display the version on the Apple Connect"
        )
        var buildNumber: String

        @Argument(
            help: """
            The marketing version to deploy. This value is used to display the version on the App Store.
            This value can be the tag of the version.
            """
        )
        var tag: String

        @OptionGroup
        var options: Options

        @Option(
            name: [.customLong("keychain")],
            help: ArgumentHelp(
                "Name (without `.keychain-db`) of an existing keychain that holds the signing certs.",
                discussion: """
                When set, the keychain is unlocked and prepended to the user search list for the \
                duration of the deploy, then the original search list is restored. Use this when \
                certs were previously installed via `executor security match install --keychain <name>`. \
                When omitted, the deploy behaves exactly as before (uses the default keychain).
                """
            )
        )
        var keychain: String?

        @Option(
            name: [.customLong("keychain-password")],
            help: """
            Password for the keychain specified by --keychain. When omitted, falls back to the \
            KEY_PASSWORD environment variable. Required (via flag or env var) when --keychain is set.
            """
        )
        var keychainPassword: String?

        @OptionGroup(title: "Apple API credentials")
        var appleAPI: AppleAPICredentialsOptions

        func run() async throws {
            let appleAPITokenOperation: any AppleAPITokenOperation = switch appleAPI.credentialsSource {
            case .fastlane:
                AppleAPITokenOperationFactory.make(
                    verbose: options.verbose
                )
            case .appleDeveloperAPI:
                AppleAPITokenOperationFactory.makeAppleDeveloperAPI(
                    verbose: options.verbose,
                    overrides: appleAPI.asTokenOverrides
                )
            }

            let deployOperation: any ITuneTransporter = switch appleAPI.credentialsSource {
            case .fastlane:
                ITuneTransporterFactory.make(
                    verbose: options.verbose
                )
            case .appleDeveloperAPI:
                ITuneTransporterFactory.makeAppleDeveloperAPI(
                    verbose: options.verbose
                )
            }

            let factory = try DeployKitFactory.makeDeploy(
                deployOperation: deployOperation,
                appleAPITokenOperation: appleAPITokenOperation,
                archiveServices: XcodeBuildServicesFactory.makeXcodeCommandForArchive(),
                exportArchiveServices: XcodeBuildServicesFactory.makeXcodeCommandForExportArchive(),
                version: AgvToolOperationFactory.makeOperation(
                    verbose: options.verbose
                ),
                sentryOperation: SentryOperationFactory.make(
                    projectID: options.sentryOptions.sentryProjectID,
                    authToken: options.sentryOptions.sentryAuthToken ?? SentryOperationEnvironmentVariables
                        .sentryAuthToken,
                    organizationID: options.sentryOptions
                        .sentryOrganizationID ?? SentryOperationEnvironmentVariables.sentryOrganization,
                    verbose: options.verbose
                ),
                verbose: options.verbose
            )

            let parameters = try DeployKitFactory.buildParameters(
                buildNumber: buildNumber,
                tag: tag,
                scheme: options.scheme,
                platform: options.platform,
                archivePath: options.archivePath,
                exportArchivePath: options.exportArchivePath,
                exportOptionsPlist: options.exportOptionsPlist,
                sentryProjectId: options.sentryOptions.sentryProjectID,
                enableClining: options.enableClining
            )

            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "deploy",
                verbose: options.verbose
            )

            try await factory.deploy(options: parameters)
        }
    }

    struct Notarize: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "notarize",
            abstract: "Test swift code using custom cli.",
            discussion: "This is a test command. can work with swift package manager or Xcode project.",
            subcommands: [
                Xcode.self,
                SPM.self
            ],
            defaultSubcommand: Xcode.self
        )

        private struct Xcode: AsyncParsableCommand {
            static let configuration = CommandConfiguration(
                commandName: "xcode",
                abstract: "Notarize using xcode",
                discussion: ""
            )

            @Argument(
                help: "The build number to deploy. This value is used to display the version on the Apple Connect"
            )
            var buildNumber: String

            @Argument(
                help: """
                The marketing version to deploy. This value is used to display the version on the App Store.
                This value can be the tag of the version.
                """
            )
            var tag: String

            @OptionGroup
            var options: Options

            @OptionGroup(title: "Apple API credentials")
            var appleAPI: AppleAPICredentialsOptions

            func run() async throws {
                let appleAPITokenOperation: any AppleAPITokenOperation = switch appleAPI.credentialsSource {
                case .fastlane:
                    AppleAPITokenOperationFactory.make(
                        verbose: options.verbose
                    )
                case .appleDeveloperAPI:
                    AppleAPITokenOperationFactory.makeAppleDeveloperAPI(
                        verbose: options.verbose,
                        overrides: appleAPI.asTokenOverrides
                    )
                }

                let factory = try DeployKitFactory.makeNotarize(
                    deployOperation: NotaryToolOperationFactory.make(
                        verbose: options.verbose
                    ),
                    staplerOperation: StaplerOperationFactory.make(),
                    zipArchiveService: ArchiveServiceFactory.makeZipCLI(verbose: options.verbose),
                    appleAPITokenOperation: appleAPITokenOperation,
                    archiveServices: XcodeBuildServicesFactory.makeXcodeCommandForArchive(),
                    exportArchiveServices: XcodeBuildServicesFactory.makeXcodeCommandForExportArchive(),
                    version: AgvToolOperationFactory.makeOperation(
                        verbose: options.verbose
                    ),
                    sentryOperation: SentryOperationFactory.make(
                        projectID: options.sentryOptions.sentryProjectID,
                        authToken: options.sentryOptions
                            .sentryAuthToken ?? SentryOperationEnvironmentVariables
                            .sentryAuthToken,
                        organizationID: options.sentryOptions
                            .sentryOrganizationID ?? SentryOperationEnvironmentVariables.sentryOrganization,
                        verbose: options.verbose
                    ),
                    verbose: options.verbose
                )

                let parameters = try DeployKitFactory.buildParameters(
                    buildNumber: buildNumber,
                    tag: tag,
                    scheme: options.scheme,
                    platform: options.platform,
                    archivePath: options.archivePath,
                    exportArchivePath: options.exportArchivePath,
                    exportOptionsPlist: options.exportOptionsPlist,
                    sentryProjectId: options.sentryOptions.sentryProjectID
                )

                try await factory.deploy(options: parameters)
            }
        }

        private struct SPM: AsyncParsableCommand {
            static let configuration = CommandConfiguration(
                commandName: "spm",
                abstract: "Notarize using xcode",
                discussion: ""
            )

            @Argument(
                help: "The build number to deploy. This value is used to display the version on the Apple Connect"
            )
            var buildNumber: String

            @Argument(
                help: """
                The marketing version to deploy. This value is used to display the version on the App Store.
                This value can be the tag of the version.
                """
            )
            var tag: String

            @Option(
                help: """
                The bundle id of the executable. Example fr.intech-consulting
                Do not put the scheme, it will be added automatically 
                """
            )
            var bundleID: String = "fr.intech-consulting"

            @OptionGroup(title: "The SPM options")
            var options: OptionsSPM

            @Option(
                help: """
                The deployment type. The default value is: pkg it's only working on macOS.
                But you can use zip type that need to work on macOS and linux.
                """
            )
            var deployType: DeployCLIType = .pkg

            @OptionGroup(title: "Apple API credentials")
            var appleAPI: AppleAPICredentialsOptions

            func run() async throws {
                let appleAPITokenOperation: any AppleAPITokenOperation = switch appleAPI.credentialsSource {
                case .fastlane:
                    AppleAPITokenOperationFactory.make(
                        verbose: options.verbose
                    )
                case .appleDeveloperAPI:
                    AppleAPITokenOperationFactory.makeAppleDeveloperAPI(
                        verbose: options.verbose,
                        overrides: appleAPI.asTokenOverrides
                    )
                }

                let factory = DeployKitFactory.makeNotarizeSPM(
                    type: deployType,
                    archs: Set(options.archs),
                    swiftBuildService: SwiftPackage.buildService(),
                    notaryToolOperation: NotaryToolOperationFactory.make(
                        verbose: options.verbose
                    ),
                    appleAPITokenOperation: appleAPITokenOperation,
                    lipoService: SwiftPackage.makeLipoService(),
                    securityFindIdentityUseCase: SecurityKitFactory.makeSecurityFindIdentityUseCase(),
                    codesignServices: SecurityKitFactory.makeCodesignServices(),
                    pkgServices: DeployKitFactory.makePkgServices(),
                    archiveService: ArchiveServiceFactory.makeArchivesZipCLI(verbose: options.verbose),
                    staplerOperation: StaplerOperationFactory.make(),
                    defaultBundleID: bundleID,
                    verbose: options.verbose
                )

                let parameters = try DeployKitFactory.buildParametersSPM(
                    buildNumber: buildNumber,
                    tag: tag,
                    scheme: options.scheme,
                    exportArchivePath: options.exportArchivePath,
                    enableClining: options.enableClining,
                    bundleID: bundleID
                )

                try await factory.deploy(options: parameters)
            }
        }
    }
}

extension SwiftBuildArch: ExpressibleByArgument {}
extension DeployCLIType: ExpressibleByArgument {}
