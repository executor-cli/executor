import ArgumentParser
import Foundation
import LoggingKitWrapper
import SecurityKit

/// Shared `ParsableArguments` group for `executor security match ...` and
/// for any other command that needs to resolve a `MatchSource` (e.g.
/// `executor xcodebuild archive --with-build-keychain`).
struct MatchParameters: ParsableArguments {
    @Option(
        help: "The AWS S3 endpoint. If it's empty the cli check `AWS_S3_ENDPOINT`",
        transform: URL.init(
            string:
        )
    )
    var endpoint: URL?

    @Option(
        help: "The AWS S3 Access Key ID. If it's empty the cli check `AWS_ACCESS_KEY_ID`"
    )
    var accessKeyID: String?

    @Option(
        help: "The AWS S3 Secret Key. If it's empty the cli check `AWS_SECRET_ACCESS_KEY`"
    )
    var secretKey: String?

    @Option(
        help: """
        The AWS S3 Bucket Name. The root folder. default: \"ios-certificates-fastlane\".
        If it's empty the cli check `AWS_BUCKET_NAME`
        """
    )
    var bucket: String?

    @Option(
        help: "The AWS Client S3 timeout. If it's empty the cli check `AWS_S3_CLIENT_TIMEOUT`",
        transform: TimeInterval.init
    )
    var clientTimeout: TimeInterval?

    @Option(
        help: """
        The AWS S3 region. default: \"us-west-2\". If it's empty the cli check `AWS_REGION`
        """
    )
    var region: String?

    @Option(
        help: "The team ID name."
    )
    var teamID: String?

    @Option(
        help: "The type of certificate. Can be: appstore, adhoc, enterprise or development default: \"appstore\""
    )
    var type: MatchCertType = .appstore

    @Option(
        help: "The system type if we use default or fastlane folders system to be able to fetch certs/profiles."
    )
    var systemType: MatchRegexFactory.MatchRegexType = .default

    @Option(
        help: """
        The source used to fetch certificates and provisioning profiles. \
        Possible values: \"remote-storage\" (AWS S3), \"apple-developer-api\" (App Store Connect API). \
        Default: \"remote-storage\".
        """
    )
    var source: MatchSourceFactory.MatchSourceType = .remoteStorage

    @Option(
        help: """
        App Store Connect API issuer ID override. If empty the cli checks \
        `APP_STORE_CONNECT_API_KEY_ISSUER_ID` (GitLab CI), \
        then `APP_STORE_CONNECT_ISSUER_ID` (legacy).
        """
    )
    var issuerID: String?

    @Option(
        help: """
        App Store Connect API key ID override. If empty the cli checks \
        `APP_STORE_CONNECT_API_KEY_KEY_ID` (GitLab CI), \
        then `APP_STORE_CONNECT_KEY_ID` (legacy).
        """
    )
    var privateKeyID: String?

    @Option(
        help: """
        App Store Connect API private key override. Accepts either raw PEM \
        (starts with `-----BEGIN`) or a base64-encoded PEM; the format is \
        auto-detected. If empty the cli checks `APP_STORE_CONNECT_API_KEY_KEY` \
        (base64-encoded, gated by `APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64`), \
        then `APP_STORE_CONNECT_PRIVATE_KEY` (raw PEM, legacy).
        """
    )
    var privateKey: String?
}

/// Builds the appropriate `MatchSource` (remote storage or Apple Developer API)
/// from `MatchParameters` and the surrounding environment.
func makeMatchSource(
    options: MatchParameters,
    logger: any LoggerWrapper,
    verbose: Bool = false
) throws -> any MatchSource {
    switch options.source {
    case .remoteStorage:
        let parameters = SecurityKitFactory.makeMatchParameters(
            host: options.endpoint,
            accessKeyID: options.accessKeyID,
            secretKey: options.secretKey,
            bucket: options.bucket,
            timeout: options.clientTimeout,
            region: options.region
        )
        return try SecurityKitFactory.makeMatchSource(
            type: .remoteStorage,
            remoteStorageParameters: parameters,
            encryptionPassword: SecurityEnvironmentVariables.encryptionSecret,
            regexType: options.systemType,
            logger: logger,
            verbose: verbose,
            teamIdentifier: options.teamID
        )
    case .appleDeveloperAPI:
        let credentials = try AppleAPICredentialsResolver.resolve(
            issuerIDOverride: options.issuerID,
            privateKeyIDOverride: options.privateKeyID,
            privateKeyOverride: options.privateKey
        )
        return try SecurityKitFactory.makeMatchSource(
            type: .appleDeveloperAPI,
            appleAPICredentials: credentials,
            logger: logger,
            verbose: verbose,
            teamIdentifier: nil
        )
    }
}

// MARK: - Per-source argument groups

//
// The legacy `MatchParameters` above is retained for callers that still need a
// `--source` selector (currently `executor xcodebuild archive --with-build-keychain`).
// The `executor security match …` subcommands now select their source via a
// positional sub-subcommand, so they only need the flags relevant to one backend.

/// Cross-source `executor security match` flags: certificate type + team id.
struct SharedMatchParameters: ParsableArguments {
    @Option(
        help: "The team ID name."
    )
    var teamID: String?

    @Option(
        help: "The type of certificate. Can be: appstore, adhoc, enterprise or development default: \"appstore\""
    )
    var type: MatchCertType = .appstore

    @Option(
        name: [.customLong("certificate")],
        help: "The certificate formats. default: \"cer, p12\""
    )
    var certifcates: [CertificateFormat] = CertificateFormat.allCases

    @Option(
        name: [.customLong("platform")],
        help: "The provisioning profile formats. default: \"iOS, macOS\""
    )
    var platforms: [MatchPlatform] = [MatchPlatform.iOS, MatchPlatform.macOS]
}

/// Remote-storage (AWS S3) specific flags.
struct RemoteStorageMatchParameters: ParsableArguments {
    @Option(
        help: "The AWS S3 endpoint. If it's empty the cli check `AWS_S3_ENDPOINT`",
        transform: URL.init(
            string:
        )
    )
    var endpoint: URL?

    @Option(
        help: "The AWS S3 Access Key ID. If it's empty the cli check `AWS_ACCESS_KEY_ID`"
    )
    var accessKeyID: String?

    @Option(
        help: "The AWS S3 Secret Key. If it's empty the cli check `AWS_SECRET_ACCESS_KEY`"
    )
    var secretKey: String?

    @Option(
        help: """
        The AWS S3 Bucket Name. The root folder. default: \"ios-certificates-fastlane\".
        If it's empty the cli check `AWS_BUCKET_NAME`
        """
    )
    var bucket: String?

    @Option(
        help: "The AWS Client S3 timeout. If it's empty the cli check `AWS_S3_CLIENT_TIMEOUT`",
        transform: TimeInterval.init
    )
    var clientTimeout: TimeInterval?

    @Option(
        help: """
        The AWS S3 region. default: \"us-west-2\". If it's empty the cli check `AWS_REGION`
        """
    )
    var region: String?

    @Option(
        help: "The system type if we use default or fastlane folders system to be able to fetch certs/profiles."
    )
    var systemType: MatchRegexFactory.MatchRegexType = .optimized
}

/// Builds an S3-backed `MatchSource` from `RemoteStorageMatchParameters`.
func makeRemoteStorageMatchSource(
    _ options: RemoteStorageMatchParameters,
    matchParameters: SharedMatchParameters,
    logger: any LoggerWrapper,
    verbose: Bool = false
) throws -> any MatchSource {
    let parameters = SecurityKitFactory.makeMatchParameters(
        host: options.endpoint,
        accessKeyID: options.accessKeyID,
        secretKey: options.secretKey,
        bucket: options.bucket,
        timeout: options.clientTimeout,
        region: options.region
    )
    return try SecurityKitFactory.makeMatchSource(
        type: .remoteStorage,
        remoteStorageParameters: parameters,
        encryptionPassword: SecurityEnvironmentVariables.encryptionSecret,
        regexType: options.systemType,
        logger: logger,
        verbose: verbose,
        teamIdentifier: matchParameters.teamID
    )
}

/// Builds an App Store Connect-backed `MatchSource` from ``AppleAPICredentialsOptions``.
func makeAppleDeveloperAPIMatchSource(
    _ options: AppleAPICredentialsOptions,
    logger: any LoggerWrapper,
    verbose: Bool = false
) throws -> any MatchSource {
    let credentials = try AppleAPICredentialsResolver.resolve(
        issuerIDOverride: options.issuerID,
        privateKeyIDOverride: options.privateKeyID,
        privateKeyOverride: options.privateKey
    )
    return try SecurityKitFactory.makeMatchSource(
        type: .appleDeveloperAPI,
        appleAPICredentials: credentials,
        logger: logger,
        verbose: verbose,
        teamIdentifier: nil
    )
}

// MARK: - ExpressibleByArgument conformances

extension MatchRegexFactory.MatchRegexType: ExpressibleByArgument {
    public static var allValueStrings: [String] {
        allCases.map(\.rawValue)
    }
}

extension MatchSourceFactory.MatchSourceType: ExpressibleByArgument {
    public static var allValueStrings: [String] {
        allCases.map(\.rawValue)
    }
}

extension CertificateFormat: ExpressibleByArgument {
    public static var allValueStrings: [String] {
        allCases.map(\.rawValue)
    }
}

extension MatchPlatform: ExpressibleByArgument {
    public static var allValueStrings: [String] {
        allCases.map(\.rawValue)
    }
}
