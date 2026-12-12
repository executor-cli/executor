import CommandLineKit
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

/// Reads and parses installed `.mobileprovision` files.
///
/// Used by ``XcodeDeploy/Deploy/DryRun`` to verify that at least one
/// non-expired provisioning profile is installed (optionally filtered by
/// bundle ID) before paying for a full archive run.
public protocol ProvisioningProfileService: Sendable {
    /// Lists profiles found under the configured directories, parsed into
    /// ``ProvisioningProfile``. Profiles that fail to parse (corrupt plist,
    /// missing fields, CMS decode failure) are logged at `.error` and
    /// skipped — listing must remain best-effort so a single broken file
    /// doesn't block the diagnostic.
    func list() async throws -> [ProvisioningProfile]

    /// Strict decoding for staged profiles. Any CMS or plist error stops installation.
    func decodeProfile(at path: AbsolutePath) async throws -> ProvisioningProfile

    func deleteProfiles() throws
}

/// Default ``ProvisioningProfileService``. **Intentionally `internal`** —
/// callers outside `SecurityKit` go through ``ProvisioningProfileServiceFactory``
/// so the concrete type stays an implementation detail.
struct ProvisioningProfileServiceDefault: ProvisioningProfileService {
    private let logger: any LoggerWrapper
    private let verbose: Bool
    private let directories: [AbsolutePath]
    private let fileManager: FileManagerProtocol

    init(
        logger: any LoggerWrapper,
        verbose: Bool = false,
        directories: [AbsolutePath]? = nil,
        fileManager: FileManagerProtocol = FileManager.default
    ) {
        self.logger = logger
        self.verbose = verbose
        self.directories = directories ?? Self.defaultDirectories
        self.fileManager = fileManager
    }

    func decodeProfile(at path: AbsolutePath) async throws -> ProvisioningProfile {
        let data = try await Self.extractPlist(from: path, verbose: verbose)
        return try ProvisioningProfile.parse(plistData: data, path: path)
    }

    func list() async throws -> [ProvisioningProfile] {
        var profiles: [ProvisioningProfile] = []
        for dir in directories {
            guard fileManager.fileExists(atPath: dir.pathString) else {
                logger.debug(
                    for: Self.self,
                    message: "[provisioning-profiles] skipping non-existent directory \(dir.pathString)"
                )
                continue
            }

            let entries: [URL]
            do {
                entries = try fileManager
                    .contentsOfDirectory(
                        at: dir.path,
                        includingPropertiesForKeys: nil,
                        options: []
                    )
            } catch {
                logger.error(
                    for: Self.self,
                    message: "[provisioning-profiles] failed to read \(dir.pathString): \(error)"
                )
                continue
            }
            let profilePaths = entries
                .filter { $0.pathExtension == "mobileprovision" || $0.pathExtension == ".provisionprofile" }
                .compactMap { try? AbsolutePath(validating: $0.path()) }
            logger.debug(
                for: Self.self,
                message: "[provisioning-profiles] scanning \(profilePaths.count) file(s) under \(dir.pathString)"
            )
            for path in profilePaths {
                do {
                    try await profiles.append(decodeProfile(at: path))
                } catch {
                    logger.error(
                        for: Self.self,
                        message: "[provisioning-profiles] skipping \(path.pathString): \(error)"
                    )
                }
            }
        }
        return profiles
    }

    func deleteProfiles() throws {
        try directories.forEach {
            let profiles: AbsolutePath = $0
            let files = try fileManager.contentsOfDirectory(
                at: profiles.path,
                includingPropertiesForKeys: nil,
                options: []
            )

            logger.debug(for: Self.self, message: "Removing profiles...")

            for file in files {
                logger.debug(for: Self.self, message: "removing \(file.lastPathComponent)")
                try fileManager.removeItem(at: file)
            }

            logger.debug(for: Self.self, message: "Removed all profiles...")
        }
    }

    /// Runs `security cms -D -i <path>` and returns the decoded plist bytes.
    static func extractPlist(from path: AbsolutePath, verbose: Bool) async throws -> Data {
        let command = CommandRunner.Command(
            "/usr/bin/security",
            arguments: ["cms", "-D", "-i", path.pathString]
        )
        if verbose {
            print(command.redactedCommandLine)
        }

        return try await CommandRunner.run(command).stdout
    }

    /// Standard install locations:
    /// - Xcode 16+: `~/Library/Developer/Xcode/UserData/Provisioning Profiles/`
    /// - Legacy:    `~/Library/MobileDevice/Provisioning Profiles/`
    static var defaultDirectories: [AbsolutePath] {
        [
            AbsolutePath.xcodeProfilesDirectory
        ]
    }
}
