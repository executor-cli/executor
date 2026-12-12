import ExecutorCore
import Foundation

/// Snapshot staged files before modifying the keychain. Only decoded UUIDs and known
/// extensions can become filenames, including when reading a recovery journal.
public struct ProfileInstallation: Sendable {
    struct Item: Codable, Sendable {
        let uuid: UUID
        let format: ProvisioningProfileFormat
        let bytes: Data

        var filename: String {
            uuid.uuidString + "." + format.rawValue
        }
    }

    let items: [Item]

    public init(_ profiles: [ProvisioningProfile]) throws {
        var unique: [String: Data] = [:]
        var items: [Item] = []
        for profile in profiles {
            guard let uuid = UUID(uuidString: profile.uuid),
                  uuid.uuidString == profile.uuid.uppercased(),
                  let format = ProvisioningProfileFormat(rawValue: profile.path.extension?.lowercased() ?? "")
            else {
                throw SecurityError.invalidProfile(
                    name: profile.name,
                    reason: "Invalid UUID or profile extension."
                )
            }

            let bytes = try Data(contentsOf: profile.path.path)
            let item = Item(uuid: uuid, format: format, bytes: bytes)
            if let previous = unique[item.filename] {
                guard previous == bytes else {
                    throw SecurityError.invalidProfile(
                        name: profile.name,
                        reason: "Conflicting UUID \(uuid)."
                    )
                }

                continue
            }
            unique[item.filename] = bytes
            items.append(item)
        }
        self.items = items
    }
}

struct ProfileStore {
    private struct Change: Codable {
        let item: ProfileInstallation.Item
        let original: Data?
    }

    let directory: AbsolutePath
    let fileManager: any FileManagerProtocol
    var publish: (URL, URL) throws -> Void = { try FileManager.default.linkItem(at: $0, to: $1) }

    private func recoveryDirectory(_ id: UUID) -> AbsolutePath {
        directory.parentDirectory
            .appending(component: ".executor-" + directory.basename + "-" + id.uuidString)
    }

    private func read(_ path: AbsolutePath) throws -> Data? {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: path.pathString)
            guard attributes[.type] as? FileAttributeType == .typeRegular else {
                throw SecurityError.invalidProfile(name: path.basename, reason: "Expected a regular file.")
            }

            return try Data(contentsOf: path.path)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    func install(_ batch: ProfileInstallation) throws -> MatchInstalledProfiles {
        var reused: [AbsolutePath] = []
        var changes: [Change] = []
        for item in batch.items {
            let path = directory.appending(component: item.filename)
            let original = try read(path)
            if original == item.bytes {
                reused.append(path)
            } else {
                changes.append(Change(item: item, original: original))
            }
        }
        guard !changes.isEmpty else {
            return MatchInstalledProfiles(installed: [], replaced: [], reused: reused)
        }

        let id = UUID()
        let recovery = recoveryDirectory(id)
        let journal = recovery.appending(component: "profiles.plist")
        try fileManager.createDirectory(
            at: directory.path,
            withIntermediateDirectories: true,
            attributes: nil
        )
        try fileManager.createDirectory(
            at: recovery.path, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700]
        )
        var applied: [Change] = []
        do {
            try PropertyListEncoder().encode(changes).write(to: journal.path, options: .atomic)
            for change in changes {
                try apply(change, staging: recovery)
                applied.append(change)
            }
        } catch {
            let failure = error
            do {
                try undo(applied)
                try fileManager.removeItem(at: recovery.path)
            } catch {
                throw SecurityError.invalidProfile(
                    name: journal.pathString,
                    reason: "Install failed (\(failure.localizedDescription)). " +
                        "Rollback failed (\(error.localizedDescription))."
                )
            }
            throw failure
        }
        return MatchInstalledProfiles(
            installed: changes.map { directory.appending(component: $0.item.filename) },
            replaced: changes.filter { $0.original != nil }
                .map { directory.appending(component: $0.item.filename) },
            reused: reused,
            installationID: id,
            journal: journal
        )
    }

    private func apply(_ change: Change, staging: AbsolutePath) throws {
        let path = directory.appending(component: change.item.filename)
        if let original = change.original {
            guard try read(path) == original else {
                throw SecurityError.invalidProfile(
                    name: path.basename,
                    reason: "Changed during installation."
                )
            }

            try change.item.bytes.write(to: path.path, options: .atomic)
        } else {
            // Publish a complete file exclusively. A concurrent creator must win.
            let temp = staging.appending(component: change.item.filename)
            try change.item.bytes.write(to: temp.path, options: .withoutOverwriting)
            try publish(temp.path, path.path)
            try? fileManager.removeItem(at: temp.path)
        }
    }

    func restore(_ id: UUID) throws {
        let recovery = recoveryDirectory(id)
        let journal = recovery.appending(component: "profiles.plist")
        let data = try Data(contentsOf: journal.path)
        let changes = try PropertyListDecoder().decode([Change].self, from: data)
        try undo(changes)
        try fileManager.removeItem(at: recovery.path)
    }

    private func undo(_ changes: [Change]) throws {
        var failure: (any Error)?
        for change in changes.reversed() {
            let path = directory.appending(component: change.item.filename)
            do {
                let current = try read(path)
                if current == change.original {
                    continue
                }
                guard current == change.item.bytes else {
                    throw SecurityError.invalidProfile(
                        name: path.basename,
                        reason: "Changed since installation."
                    )
                }

                if let original = change.original {
                    try original.write(to: path.path, options: .atomic)
                } else {
                    try fileManager.removeItem(at: path.path)
                }
            } catch {
                failure = error
            }
        }
        if let failure {
            throw failure
        }
    }
}
