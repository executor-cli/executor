import CommandLineKit
import ExecutorCore
import Foundation

/// A factory responsible for creating instances conforming to `AgvToolOperation`.
public enum AgvToolOperationFactory: Sendable {
    /// Creates a new instance of `AgvToolOperation`.
    ///
    /// - Parameter verbose: Indicates whether the operation should output verbose logs. Defaults to `false`.
    /// - Returns: An object conforming to `AgvToolOperation`.
    public static func makeOperation(verbose: Bool = false) -> any AgvToolOperation {
        AgvToolOperationDefault(verbose: verbose)
    }
}

/// A protocol defining operations for managing versioning using `agvtool`.
///
/// Conforming types are expected to implement methods that update the build version and marketing version.
public protocol AgvToolOperation: Sendable {
    /// Sets a new build version using `agvtool`.
    ///
    /// - Parameter newVersion: The new build version to set.
    /// - Throws: An error if the operation fails.
    func setNewVersion(_ newVersion: String) async throws

    /// Sets a new marketing version using `agvtool`.
    ///
    ///     This function need to be use with the git tag value.
    ///
    /// - Parameter newMarketingVersion: The new marketing version to set.
    /// - Throws: An error if the operation fails.
    func setNewMarketingVersion(_ newMarketingVersion: String) async throws
}

struct AgvToolOperationDefault: AgvToolOperation, Sendable {
    private let verbose: Bool

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func setNewVersion(_ newVersion: String) async throws {
        try await agvtool(["new-version", newVersion])
    }

    func setNewMarketingVersion(_ newMarketingVersion: String) async throws {
        try await agvtool(["new-marketing-version", newMarketingVersion])
        // agvtool only edits Info.plist; projects since Xcode 11 keep the version in MARKETING_VERSION.
        let updated = try Self.setMarketingVersionBuildSetting(
            newMarketingVersion,
            inProjectsUnder: URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        )
        if verbose {
            print("MARKETING_VERSION updated in \(updated) project(s)")
        }
    }

    /// Sets every `MARKETING_VERSION` build setting of the `.xcodeproj` bundles in `directory`.
    /// - Returns: The number of projects that were changed.
    static func setMarketingVersionBuildSetting(
        _ version: String,
        inProjectsUnder directory: URL
    ) throws -> Int {
        let isPlain = version.allSatisfy { $0.isLetter || $0.isNumber || $0 == "." || $0 == "_" }
        let value = isPlain ? version : "\"\(version)\""
        let projects = try FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        )
        .filter { $0.pathExtension == "xcodeproj" }
        var updated = 0
        for project in projects {
            let pbxproj = project.appending(path: "project.pbxproj")
            let contents = try String(contentsOf: pbxproj, encoding: .utf8)
            let replaced = contents.replacingOccurrences(
                of: #"MARKETING_VERSION = [^;]*;"#,
                with: "MARKETING_VERSION = \(value);",
                options: .regularExpression
            )
            guard replaced != contents else { continue }

            try replaced.write(to: pbxproj, atomically: true, encoding: .utf8)
            updated += 1
        }
        return updated
    }

    private func agvtool(_ arguments: [String]) async throws {
        let result = try await CommandRunner.output(
            of: .init("/usr/bin/xcrun", arguments: ["agvtool", "-noscm"] + arguments),
            verbose: verbose
        )
        if verbose {
            print("The result:\n\(result)")
        }
    }
}
