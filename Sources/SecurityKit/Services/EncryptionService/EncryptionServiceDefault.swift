import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path

public enum EncryptionServiceFactory: Sendable {
    public static func make(
        logger: any LoggerWrapper,
        fileManager: FileManagerProtocol = FileManager.default,
        verbose: Bool = false,
        openSSL: any OpenSSLService
    ) -> any EncryptionService {
        EncryptionServiceDefault(
            fileManager: fileManager,
            logger: logger,
            verbose: verbose,
            openSSL: openSSL
        )
    }
}

struct EncryptionServiceDefault: EncryptionService, Sendable {
    private let fileManager: FileManagerProtocol
    private let logger: any LoggerWrapper
    private let verbose: Bool
    private let openSSL: any OpenSSLService

    init(
        fileManager: FileManagerProtocol,
        logger: any LoggerWrapper,
        verbose: Bool,
        openSSL: any OpenSSLService
    ) {
        self.fileManager = fileManager
        self.logger = logger
        self.verbose = verbose
        self.openSSL = openSSL
    }

    func encrypt(path: AbsolutePath, using password: String?) async throws {
        guard let password else {
            logger.error(for: Self.self, message: "Not found password to encrypt")
            throw SecurityError.notFoundEncryptionPassword
        }

        if fileManager.isDirectory(at: path.path) {
            if verbose {
                logger.debug(for: Self.self, message: "Encrypting path: \(path) is folder")
            }

            let files = files(at: path)
            for file in files {
                if verbose {
                    logger.debug(for: Self.self, message: "- \(file)")
                }
                try await encrypt(path: file, using: password)
            }
        } else {
            if verbose {
                logger.debug(for: Self.self, message: "Encrypting path: \(path)")
            }
            try await encrypt(file: path, password: password)
            if verbose {
                logger.debug(for: Self.self, message: "Encrypted path \(path)")
            }
        }
    }

    func decrypt(path: AbsolutePath, using password: String?) async throws {
        guard let password else {
            logger.error(for: Self.self, message: "No found password")
            throw SecurityError.notFoundEncryptionPassword
        }

        if fileManager.isDirectory(at: path.path) {
            if verbose {
                logger.debug(for: Self.self, message: "Decrypting path: \(path) is folder")
            }
            let files = files(at: path)
            for file in files {
                logger.debug(for: Self.self, message: "- \(file)")
                try await decrypt(path: file, using: password)
            }
        } else {
            if verbose {
                logger.debug(for: Self.self, message: "Decrypting path: \(path) is file")
            }
            try await decrypt(file: path, password: password)
            if verbose {
                logger.debug(for: Self.self, message: "Decrypted path: \(path)")
            }
        }
    }

    private func files(at path: AbsolutePath) -> [AbsolutePath] {
        do {
            return try fileManager
                .contentsOfDirectory(
                    at: path.path,
                    includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles]
                )
                .map { try AbsolutePath(validating: $0.path) }
        } catch {
            logger.error(for: Self.self, message: "Failed to get files from path: \(path) ")
            return []
        }
    }

    private func encrypt(file: AbsolutePath, password: String) async throws {
        do {
            try await openSSL.encryptFile(at: file, password: password)
        } catch {
            logger.error(for: Self.self, message: "Failed to encrypt file: \(file), error: \(error)")
            throw error
        }
    }

    private func decrypt(file: AbsolutePath, password: String) async throws {
        do {
            try await openSSL.decryptFile(at: file, password: password)
        } catch {
            logger.error(for: Self.self, message: "Failed to decrypt file: \(file), error: \(error)")
            throw error
        }
    }
}
