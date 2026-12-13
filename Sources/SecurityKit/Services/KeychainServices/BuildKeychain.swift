import Foundation
import Path

enum BuildKeychain {
    static func name(_ value: String?) throws -> String {
        guard let value, !value.isEmpty, value != ".", value != "..",
              value == value.trimmingCharacters(in: .whitespacesAndNewlines),
              value.rangeOfCharacter(from: .controlCharacters) == nil,
              !value.contains("$"), !value.contains("/"), !value.contains("\\"), !value.contains("\""),
              value.lowercased() != "login",
              !value.lowercased().hasSuffix(".keychain"),
              !value.lowercased().hasSuffix(".keychain-db")
        else { throw SecurityError.invalidBuildKeychain }

        return value
    }

    /// Never follow a link to a different keychain, even when login is not the default.
    static func validateDestination(_ path: AbsolutePath) throws {
        let login = path.parentDirectory.appending(component: "login.keychain-db")
        guard !samePath(path, login) else { throw SecurityError.invalidBuildKeychain }

        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: path.pathString)
            guard attributes[.type] as? FileAttributeType == .typeRegular,
                  (attributes[.referenceCount] as? NSNumber)?.intValue == 1
            else { throw SecurityError.invalidBuildKeychain }
        } catch CocoaError.fileReadNoSuchFile {
            // A new build keychain has no file yet.
        }
    }

    static func parse(_ line: String) throws -> AbsolutePath {
        var path = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if path.hasPrefix("\""), path.hasSuffix("\"") {
            path = String(path.dropFirst().dropLast())
        }
        guard path.hasPrefix("/"), !path.contains("\""), !path.contains("\n") else {
            throw SecurityError.invalidKeychainSearchList
        }

        return try AbsolutePath(validating: path)
    }

    static func samePath(_ lhs: AbsolutePath, _ rhs: AbsolutePath) -> Bool {
        lhs.path.resolvingSymlinksInPath().path.caseInsensitiveCompare(
            rhs.path.resolvingSymlinksInPath().path
        ) == .orderedSame
    }

    static func prepending(_ target: AbsolutePath, to paths: [AbsolutePath]) -> [AbsolutePath] {
        [target] + paths.filter { !samePath($0, target) }
    }
}

extension KeychainServices {
    func userSearchList() async throws -> [AbsolutePath] {
        try await listKeychains(for: .user).map { try AbsolutePath(validating: $0) }
    }

    func validateDisposableKeychain(_ target: AbsolutePath, name: String) async throws {
        try BuildKeychain.validateDestination(target)
        if let current = try await configuredUserDefaultKeychain(), BuildKeychain.samePath(target, current) {
            throw SecurityError.cannotDeleteDefaultKeychain(name: name)
        }
        if let login = try await configuredLoginKeychain(), BuildKeychain.samePath(target, login) {
            throw SecurityError.cannotDeleteDefaultKeychain(name: name)
        }
    }

    /// Edit only the target's position. Never write back the list read before a build.
    private func positionKeychain(_ target: AbsolutePath, at index: Int?) async throws {
        let current = try await userSearchList()
        var updated = current.filter { !BuildKeychain.samePath($0, target) }
        if let index {
            updated.insert(target, at: min(index, updated.count))
        }
        guard updated != current else { return }

        try await setSearchList(updated, domain: .user)
        guard try await userSearchList() == updated else { throw SecurityError.invalidKeychainSearchList }
    }

    func registerBuildKeychain(_ target: AbsolutePath) async throws {
        try await positionKeychain(target, at: 0)
    }

    func removeFromSearchList(_ target: AbsolutePath) async throws {
        try await positionKeychain(target, at: nil)
    }

    /// Keep a caller-owned keychain available throughout archive and export.
    public func withSigningKeychain(
        name: String,
        password: String,
        operation: (AbsolutePath) async throws -> Void
    ) async throws {
        let name = try BuildKeychain.name(name)
        guard exists(name: name) else { throw SecurityError.keychainNotFound(name: name) }

        let target = keychainPath(name: name)
        try BuildKeychain.validateDestination(target)
        if let login = try await configuredLoginKeychain(), BuildKeychain.samePath(target, login) {
            throw SecurityError.invalidBuildKeychain
        }

        try await unlockKeychain(name: name, using: password)
        guard try await !listSigningIdentities(in: target).valid.isEmpty else {
            throw SecurityError.noValidSigningIdentity
        }

        let index = try await userSearchList().firstIndex { BuildKeychain.samePath($0, target) }
        if index == 0 {
            try await operation(target)
            return
        }
        do {
            try await registerBuildKeychain(target)
            try await operation(target)
        } catch {
            try await positionKeychain(target, at: index)
            throw error
        }
        try await positionKeychain(target, at: index)
    }
}
