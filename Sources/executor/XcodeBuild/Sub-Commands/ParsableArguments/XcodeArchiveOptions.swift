import ArgumentParser
import DestinationDevices
import Path
import SecurityKit

struct XcodeArchiveOptions: ParsableArguments {
    @OptionGroup(title: "Output")
    var output: XcodeBuildOutputOptions

    @Argument(
        help: "The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.",
        completion: .file(),
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var path: AbsolutePath?

    @Option(
        help: """
        The scheme
        """
    )
    var scheme: String

    @Option(
        help: """
        The devices type, default is iOS. You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept many device type if needed.
        """
    )
    var platform: [Platform] = [.iOS]

    @Option(
        help: """
        The derivedData
        """,
        completion: .directory,
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var derivedData: AbsolutePath?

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
        completion: .file(extensions: ["plist"])
    )
    var exportOptionsPlist: AbsolutePath?

    @Flag(
        help: """
        The enableClining
        """
    )
    var enableClining: Bool = false

    // MARK: - Ephemeral build keychain (opt-in)

    @Flag(
        name: [.customLong("with-build-keychain")],
        help: ArgumentHelp(
            "Provision certs into a unique, ephemeral keychain (deleted after archive).",
            discussion: """
            When set, the archive will create a keychain named `executor-build-<uuid>`, add it to \
            the user keychain search list, install certs from the configured match source, run the \
            archive, then restore the search list and delete the keychain. Requires the \
            machine-password env var (MACHINE_PASSWORD) so private keys can be imported.
            """
        )
    )
    var withBuildKeychain: Bool = false

    @Flag(
        name: [.customLong("keep-keychain-on-failure")],
        help: "With --with-build-keychain, leave the ephemeral keychain in place if the archive fails (debug aid)."
    )
    var keepKeychainOnFailure: Bool = false

    @Option(
        name: [.customLong("app-name")],
        help: "App name used by `match install` to locate certs (only with --with-build-keychain)."
    )
    var appName: String?

    @Option(
        name: [.customLong("cert-type")],
        help: "Certificate type for `match install`: appstore, adhoc, enterprise, development. Default: appstore."
    )
    var certType: MatchCertType = .appstore

    @OptionGroup
    var matchParameters: MatchParameters
}
