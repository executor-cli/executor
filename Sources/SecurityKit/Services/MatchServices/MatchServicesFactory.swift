import ExecutorCore
import Foundation
import LoggingKitWrapper

public enum MatchServicesFactory: Sendable {
    public static func make(
        keychainService: any KeychainServices,
        matchSource: any MatchSource,
        fileManager: FileManagerProtocol = FileManager.default,
        logger: any LoggerWrapper,
        verbose: Bool = false,
        openSSL: any OpenSSLService,
        profilesDirectory: AbsolutePath = .xcodeProfilesDirectory,
        profileService: (any ProvisioningProfileService)? = nil
    ) -> any MatchServices {
        MatchServicesDefault(
            keychainService: keychainService,
            matchSource: matchSource,
            openSSL: openSSL,
            fileManager: fileManager,
            logger: logger,
            verbose: verbose,
            profilesDirectory: profilesDirectory,
            profileService: profileService ?? SecurityKitFactory.makeProvisioningProfileService(
                logger: logger, verbose: verbose
            )
        )
    }
}
