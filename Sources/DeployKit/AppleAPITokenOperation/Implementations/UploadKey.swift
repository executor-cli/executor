import ExecutorCore
import Foundation

/// One private directory per token operation. Only this directory is disposable.
final class UploadKey: @unchecked Sendable {
    // All access to the owned path and all file mutations are serialized by this lock.
    private let lock = NSLock()
    private var ownedFile: AbsolutePath?
    let directory = AbsolutePath.temporary.appending(component: "executor-upload-" + UUID().uuidString)

    func write(_ token: FastlaneAPITokenJSONModel, using fileManager: any FileManagerProtocol) throws {
        guard !token.keyID.isEmpty, token.keyID.allSatisfy({
            $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_")
        }) else { throw AppleAPITokenError.invalidKeyID }

        let key = directory.appending(component: "AuthKey_\(token.keyID).p8")
        lock.lock()
        defer { lock.unlock() }
        guard ownedFile == nil else { throw AppleAPITokenError.keyCreationFailed }

        try fileManager.createDirectory(
            at: directory.path, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700]
        )
        ownedFile = key
        guard fileManager.createFile(
            atPath: key.pathString, contents: Data(token.key.utf8), attributes: [.posixPermissions: 0o600]
        ) else {
            try removeOwnedFile(using: fileManager)
            throw AppleAPITokenError.keyCreationFailed
        }
    }

    func remove(using fileManager: any FileManagerProtocol) throws {
        lock.lock()
        defer { lock.unlock() }
        try removeOwnedFile(using: fileManager)
    }

    private func removeOwnedFile(using fileManager: any FileManagerProtocol) throws {
        guard let ownedFile else { return }

        if fileManager.fileExists(atPath: ownedFile.pathString) {
            try fileManager.removeItem(at: ownedFile.path)
        }
        if fileManager.fileExists(atPath: directory.pathString) {
            let remaining = try fileManager.contentsOfDirectory(
                at: directory.path, includingPropertiesForKeys: nil, options: []
            )
            if remaining.isEmpty {
                try fileManager.removeItem(at: directory.path)
            }
        }
        self.ownedFile = nil
    }
}
