import ExecutorCore
import Foundation

/// Cross-process link between a dedicated keychain and its profile journal.
/// The marker contains only a UUID. Recovery paths are derived locally.
struct ProfileSession {
    let keychain: AbsolutePath

    var marker: AbsolutePath {
        keychain.parentDirectory.appending(component: ".executor-\(keychain.basename).profiles")
    }

    var exists: Bool {
        FileManager.default.fileExists(atPath: marker.pathString)
    }

    func record(_ id: UUID) throws {
        try Data(id.uuidString.utf8).write(to: marker.path, options: .withoutOverwriting)
    }

    func restore(in directory: AbsolutePath) throws {
        let attributes = try FileManager.default.attributesOfItem(atPath: marker.pathString)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              let id = try UUID(uuidString: String(contentsOf: marker.path, encoding: .utf8))
        else {
            throw SecurityError.invalidProfile(
                name: marker.basename,
                reason: "Invalid session journal reference."
            )
        }

        let store = ProfileStore(directory: directory, fileManager: FileManager.default)
        try store.restore(id)
        try FileManager.default.removeItem(at: marker.path)
    }
}
