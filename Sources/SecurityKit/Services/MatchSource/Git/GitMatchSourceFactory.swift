import Foundation
import LoggingKitWrapper
import Path

extension SecurityKitFactory {
    /// Scope the private clone and decrypted files to a single Match operation, including dry runs.
    public static func withGitMatchSource(
        repository: String,
        branch: String,
        accessToken: String,
        teamID: String,
        directory: AbsolutePath,
        layout: MatchRegexFactory.MatchRegexType,
        logger: any LoggerWrapper,
        verbose: Bool,
        perform: (any MatchSource, AbsolutePath) async throws -> Void
    ) async throws {
#if os(macOS) || os(Linux)
        let manager = FileManager.default
        let root = directory.appending(component: "executor-match-\(UUID().uuidString)")
        try manager.createDirectory(
            at: root.path,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        defer { try? manager.removeItem(at: root.path) }
        let git = try GitCLI(directory: URL(fileURLWithPath: root.pathString))
        guard let password = SecurityEnvironmentVariables.encryptionSecret, !password.isEmpty
        else { throw SecurityError.notFoundEncryptionPassword }

        let store = try GitSigningAssetStore(
            git: git, repository: repository, branch: branch, teamID: teamID, accessToken: accessToken
        )
        let openssl = makeOpenSSLService(
            logger: logger, openSSLCommand: makeOpenSSLCommand(logger: logger), verbose: verbose
        )
        let source = MatchSourceRemoteStorage(
            storage: store,
            encryptionService: EncryptionServiceFactory.make(
                logger: logger,
                verbose: verbose,
                openSSL: openssl
            ),
            matchRegex: MatchRegexFactory.make(regexType: layout),
            password: password,
            logger: logger,
            verbose: verbose,
            teamID: teamID
        )
        let assets = root.appending(component: "assets")
        try manager.createDirectory(at: assets.path, withIntermediateDirectories: false)
        try await perform(source, assets)
#else
        throw GitAssetError.unsupported
#endif
    }
}
