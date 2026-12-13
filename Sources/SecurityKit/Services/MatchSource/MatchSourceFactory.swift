import ExecutorCore
import Foundation
import LoggingKitWrapper
import RemoteFilesStorage

public enum MatchSourceFactory: Sendable {
    public enum MatchSourceType: String, CaseIterable, Sendable {
        case remoteStorage = "remote-storage"
        case appleDeveloperAPI = "apple-developer-api"
    }

    public static func makeRemoteStorage(
        s3Storage: any RemoteFilesStorage,
        encryptionService: any EncryptionService,
        matchRegex: any MatchRegex,
        password: String?,
        logger: any LoggerWrapper,
        verbose: Bool = false,
        teamID: String? = nil
    ) -> any MatchSource {
        MatchSourceRemoteStorage(
            storage: S3SigningAssetStore(client: s3Storage),
            encryptionService: encryptionService,
            matchRegex: matchRegex,
            password: password,
            logger: logger,
            verbose: verbose,
            teamID: teamID
        )
    }

    public static func makeAppleDeveloperAPI(
        credentials: AppleAPICredentials,
        logger: any LoggerWrapper,
        verbose: Bool = false
    ) throws -> any MatchSource {
#if os(macOS)
        return try MatchSourceAppleDeveloperAPI(
            credentials: credentials,
            logger: logger,
            verbose: verbose
        )
#else
        throw SecurityError.appleDeveloperAPIUnsupportedOnPlatform
#endif
    }

    /// Builds a `MatchSource` whose fetch / dry-run methods all throw. Use this when a
    /// `MatchServices` consumer only exercises source-agnostic operations (e.g.
    /// `deleteProfiles()`) and you need to satisfy the constructor without actually
    /// picking a backend.
    public static func makeNoop() -> any MatchSource {
        MatchSourceNoop()
    }
}
