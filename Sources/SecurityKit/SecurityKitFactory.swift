import CommandLineKit
import ExecutorCore
import Foundation
import LoggingKitWrapper
import RemoteFilesStorage
import RemoteFilesStorageAWSS3

/// Umbrella factory for every public service exposed by `SecurityKit`.
/// Single seam — concrete `*Default` structs stay internal to the module.
public enum SecurityKitFactory: Sendable {
    /// Builds the `MatchParameters` value used by S3-backed match sources.
    /// - Parameters:
    ///   - host: S3 endpoint URL; `nil` falls back to the AWS-SDK default.
    ///   - accessKeyID: AWS access key ID.
    ///   - secretKey: AWS secret access key.
    ///   - bucket: S3 bucket name.
    ///   - timeout: Client request timeout (seconds).
    ///   - region: AWS region.
    public static func makeMatchParameters(
        host: URL?,
        accessKeyID: String?,
        secretKey: String?,
        bucket: String?,
        timeout: TimeInterval?,
        region: String?
    ) -> MatchParameters {
        MatchParameters(
            host: host,
            accessKeyID: accessKeyID,
            secretKey: secretKey,
            bucket: bucket,
            timeout: timeout,
            region: region
        )
    }

    /// Builds the AWS S3-backed `RemoteFilesStorage` client used to fetch encrypted artifacts.
    /// - Parameters:
    ///   - parameters: S3 connection details (endpoint, credentials, bucket, region).
    ///   - verbose: Enables verbose AWS SDK logging when `true`.
    public static func makeRemoteFilesStorage(
        parameters: MatchParameters,
        verbose: Bool = false
    ) throws -> any RemoteFilesStorage {
        try RemoteFilesStorageFactory.aws(
            host: parameters.host,
            accessKeyID: parameters.accessKeyID,
            secretKey: parameters.secretKey,
            bucket: parameters.bucket,
            timeout: parameters.timeout,
            region: parameters.region,
            needMiddleware: parameters.needMiddleware
        )
    }

    /// Builds the configured ``MatchSource`` for the chosen backend.
    ///
    /// - Parameters:
    ///   - type: Which backend to use (`remoteStorage` is the default behavior).
    ///   - remoteStorageParameters: Required when `type == .remoteStorage`; AWS S3 configuration.
    ///   - encryptionPassword: Password used to decrypt files from S3. Required when `type ==
    /// .remoteStorage`.
    ///   - regexType: Regex layout for the S3 bucket. Ignored for `appleDeveloperAPI`.
    ///   - appleAPICredentials: Required when `type == .appleDeveloperAPI`.
    ///   - logger: Logger for both backends.
    ///   - verbose: Verbose output flag for both backends.
    public static func makeMatchSource(
        type: MatchSourceFactory.MatchSourceType,
        remoteStorageParameters: MatchParameters? = nil,
        encryptionPassword: String? = nil,
        regexType: MatchRegexFactory.MatchRegexType = .optimized,
        appleAPICredentials: AppleAPICredentials? = nil,
        logger: any LoggerWrapper,
        verbose: Bool = false,
        teamIdentifier: String? = nil
    ) throws -> any MatchSource {
        switch type {
        case .remoteStorage:
            guard let remoteStorageParameters else {
                throw SecurityError.notFoundEncryptionPassword
            }

            let storage = try makeRemoteFilesStorage(
                parameters: remoteStorageParameters,
                verbose: verbose
            )
            // Build one shared openssl service so MatchSource + EncryptionService
            // route through the same instance instead of creating duplicate loggers.
            let openSSL = makeOpenSSLService(
                logger: logger,
                openSSLCommand: SecurityKitFactory.makeOpenSSLCommand(
                    logger: logger
                ),
                verbose: verbose
            )
            let encryptionService = EncryptionServiceFactory.make(
                logger: logger,
                verbose: verbose,
                openSSL: openSSL
            )
            let matchRegex = MatchRegexFactory.make(regexType: regexType)
            return MatchSourceFactory.makeRemoteStorage(
                s3Storage: storage,
                encryptionService: encryptionService,
                matchRegex: matchRegex,
                password: encryptionPassword,
                logger: logger,
                verbose: verbose,
                teamID: teamIdentifier
            )
        case .appleDeveloperAPI:
            guard let appleAPICredentials else {
                throw SecurityError.missingAppStoreConnectIssuerID
            }

            return try MatchSourceFactory.makeAppleDeveloperAPI(
                credentials: appleAPICredentials,
                logger: logger,
                verbose: verbose
            )
        }
    }

    /// Uploads a local file or folder to the configured remote storage with
    /// owner-full-control ACL.
    /// - Parameters:
    ///   - path: Local path to upload.
    ///   - currentDirectory: Working directory used to resolve relative paths.
    ///   - remoteFilesStorage: Destination storage client.
    ///   - fileManager: File manager for filesystem reads.
    ///   - verbose: Enables verbose shell/SDK logging when `true`.
    public static func push(
        path: AbsolutePath,
        currentDirectory: AbsolutePath,
        remoteFilesStorage: any RemoteFilesStorage,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false
    ) async throws {
        try await remoteFilesStorage
            .put(
                path: path.pathString,
                into: path.pathString,
                acl: .ownerFullControl
            )
    }

    /// Builds the wrapper around the raw `/usr/bin/security` CLI.
    public static func makeSecurityServices() -> any SecurityServices {
        SecurityServicesDefault()
    }

    /// Builds the wrapper around the raw `/usr/bin/codesign` CLI.
    public static func makeCodesignServices() -> any CodesignServices {
        CodesignServicesDefault()
    }

    /// Builds the use case that parses `security find-identity` output into structured identities.
    /// - Parameters:
    ///   - securityServices: The `SecurityServices` wrapper to query identities through.
    ///   - verbose: Enables verbose shell logging when `true`.
    public static func makeSecurityFindIdentityUseCase(
        securityServices: any SecurityServices = makeSecurityServices(),
        verbose: Bool = false
    ) -> any SecurityFindIdentityUseCase {
        SecurityFindIdentityUseCaseDefault(
            securityIdentitiesUseCase: SecurityIdentitiesUseCaseDefault(),
            securityServices: securityServices,
            verbose: verbose
        )
    }

    /// Builds the service that installs/inspects `.mobileprovision` and `.provisionprofile` files.
    /// - Parameters:
    ///   - logger: Logger for install/inspection diagnostics.
    ///   - verbose: Enables verbose logging when `true`.
    public static func makeProvisioningProfileService(
        logger: any LoggerWrapper,
        verbose: Bool = false
    ) -> any ProvisioningProfileService {
        ProvisioningProfileServiceDefault(logger: logger, verbose: verbose)
    }

    /// Builds the `security match certs` orchestrator (fetch + install certificates only).
    /// - Parameters:
    ///   - source: Configured `MatchSource` backend.
    ///   - logger: Logger for step-level output.
    public static func makeOrchestratorCerts(
        source: any MatchSource,
        logger: any LoggerWrapper
    ) -> any OrchestratorCerts {
        OrchestratorCertsDefault(
            source: source,
            matchDryRunPrinter: .default,
            logger: logger
        )
    }

    /// Builds the `security match profiles` orchestrator (fetch + install profiles only).
    /// - Parameters:
    ///   - source: Configured `MatchSource` backend.
    ///   - logger: Logger for step-level output.
    public static func makeOrchestratorProfiles(
        source: any MatchSource,
        logger: any LoggerWrapper,
        type: MatchCertType = .appstore
    ) -> any OrchestratorProfiles {
        OrchestratorProfilesDefault(
            source: source,
            logger: logger,
            matchDryRunPrinter: .default,
            type: type
        )
    }

    /// Builds the `security match install` orchestrator (fetch + install both certs and profiles).
    /// - Parameters:
    ///   - source: Configured `MatchSource` backend.
    ///   - logger: Logger for step-level output.
    public static func makeOrchestratorMatch(
        source: any MatchSource,
        logger: any LoggerWrapper,
        openSSLService: any OpenSSLService,
        matchService: any MatchServices,
        keychainService: any KeychainServices,
        verbose: Bool = false
    ) -> any OrchestratorMatch {
        MatchOrchestratorDefault(
            source: source,
            logger: logger,
            matchDryRunPrinter: .default,
            openSSLService: openSSLService,
            profileService: makeProvisioningProfileService(logger: logger, verbose: verbose),
            matchService: matchService,
            keychainService: keychainService
        )
    }

    /// Builds the wrapper around `/usr/bin/security` keychain subcommands
    /// (create, unlock, list, delete, import, etc.).
    /// - Parameters:
    ///   - logger: Logger for shell command diagnostics.
    ///   - verbose: Enables verbose shell logging when `true`.
    public static func makeKeychainServices(
        logger: any LoggerWrapper,
        verbose: Bool = false,
        keychainsDirectory: AbsolutePath = .keychainsDirectory
    ) -> any KeychainServices {
        KeychainServicesDefault(
            logger: logger,
            verbose: verbose,
            securityCommand: SecurityCommandDefault(
                verbose: verbose
            ),
            keychainsDirectory: keychainsDirectory
        )
    }

    public static func makeOpenSSLCommand(
        logger: any LoggerWrapper,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false
    ) -> any OpenSSLCommand {
        OpenSSLCommandDefault(
            logger: logger,
            fileManager: fileManager,
            verbose: verbose
        )
    }

    /// Builds the openssl wrapper used by SecurityKit for cert inspection and AES file
    /// encrypt/decrypt. Single seam — `OpenSSLServiceDefault` is `internal`.
    public static func makeOpenSSLService(
        logger: any LoggerWrapper,
        openSSLCommand: any OpenSSLCommand,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false
    ) -> any OpenSSLService {
        OpenSSLServiceDefault(
            logger: logger,
            fileManager: fileManager,
            verbose: verbose,
            openSSLCommand: openSSLCommand
        )
    }

    /// Builds the openssl wrapper used by SecurityKit for cert inspection and AES file
    /// encrypt/decrypt. Single seam — `OpenSSLServiceDefault` is `internal`.
    public static func makeOpenSSLServiceEncExtension(
        logger: any LoggerWrapper,
        openSSLCommand: any OpenSSLCommand,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false
    ) -> any OpenSSLService {
        OpenSSLServiceEncExtension(
            logger: logger,
            fileManager: fileManager,
            verbose: verbose,
            openSSLCommand: openSSLCommand
        )
    }
}
