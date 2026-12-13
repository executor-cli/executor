import Foundation
import Path
@testable import SecurityKit

final class KeychainServicesMock: KeychainServices, @unchecked Sendable {
    // MARK: - createKeychain

    var createKeychainCallsCount = 0
    var createKeychainReceivedArguments: (name: String, password: String)?
    var createKeychainReceivedInvocations: [(name: String, password: String)] = []
    var createKeychainReturnValue: AbsolutePath = .root
    var createKeychainThrowableError: Error?

    @discardableResult
    func createKeychain(name: String, using password: String) throws -> AbsolutePath {
        createKeychainCallsCount += 1
        if let error = createKeychainThrowableError {
            throw error
        }
        createKeychainReceivedArguments = (name, password)
        createKeychainReceivedInvocations.append((name, password))
        return createKeychainReturnValue
    }

    // MARK: - unlockKeychain

    var unlockKeychainCallsCount = 0
    var unlockKeychainReceivedArguments: (name: String, password: String)?
    var unlockKeychainReceivedInvocations: [(name: String, password: String)] = []
    var unlockKeychainThrowableError: Error?
    var unlockKeychainClosure: ((String, String) throws -> Void)?

    func unlockKeychain(name: String, using password: String) throws {
        unlockKeychainCallsCount += 1
        unlockKeychainReceivedArguments = (name, password)
        unlockKeychainReceivedInvocations.append((name, password))
        if let closure = unlockKeychainClosure {
            try closure(name, password)
            return
        }
        if let error = unlockKeychainThrowableError {
            throw error
        }
    }

    // MARK: - deleteKeychain

    var deleteKeychainCallsCount = 0
    var deleteKeychainReceivedInvocations: [String] = []
    var deleteKeychainThrowableError: Error?

    func deleteKeychain(name: String) throws {
        if let error = deleteKeychainThrowableError {
            throw error
        }
        deleteKeychainCallsCount += 1
        deleteKeychainReceivedInvocations.append(name)
    }

    // MARK: - isDefaultKeychain

    var isDefaultKeychainCallsCount = 0
    var isDefaultKeychainReceivedInvocations: [String] = []
    var isDefaultKeychainReturnValue: Bool = false
    var isDefaultKeychainClosure: ((String) throws -> Bool)?
    var isDefaultKeychainThrowableError: Error?

    func isDefaultKeychain(name: String) throws -> Bool {
        isDefaultKeychainCallsCount += 1
        isDefaultKeychainReceivedInvocations.append(name)
        if let closure = isDefaultKeychainClosure {
            return try closure(name)
        }
        if let error = isDefaultKeychainThrowableError {
            throw error
        }
        return isDefaultKeychainReturnValue
    }

    // MARK: - listKeychain

    var listKeychainCallsCount = 0
    var listKeychainReceivedInvocations: [KeychainDomain] = []
    var listKeychainReturnValue: [String] = []
    var listKeychainThrowableError: Error?
    var listKeychainClosure: ((KeychainDomain) throws -> [String])?

    func listKeychain(
        keychainDomain: SecurityKit.KeychainDomain,
        specifiedKeychains: [String]?,
        folder: Path.AbsolutePath?
    ) throws -> [String] {
        listKeychainCallsCount += 1
        listKeychainReceivedInvocations.append(keychainDomain)
        if let closure = listKeychainClosure {
            return try closure(keychainDomain)
        }
        if let error = listKeychainThrowableError {
            throw error
        }
        return listKeychainReturnValue
    }

    // MARK: - lockKeychain

    var lockKeychainCallsCount = 0
    var lockKeychainReceivedInvocations: [String] = []
    var lockKeychainThrowableError: Error?

    func lockKeychain(name: String) throws {
        if let error = lockKeychainThrowableError {
            throw error
        }
        lockKeychainCallsCount += 1
        lockKeychainReceivedInvocations.append(name)
    }

    // MARK: - defaultKeychain

    var defaultKeychainCallsCount = 0
    var defaultKeychainReceivedInvocations: [KeychainDomain] = []
    var defaultKeychainReturnValue: AbsolutePath = .root
    var defaultKeychainThrowableError: Error?

    func defaultKeychain(
        keychainDomain: SecurityKit.KeychainDomain,
        specifiedKeychains: [String]?,
        folder: Path.AbsolutePath?
    ) throws -> Path.AbsolutePath {
        if let error = defaultKeychainThrowableError {
            throw error
        }
        defaultKeychainCallsCount += 1
        defaultKeychainReceivedInvocations.append(keychainDomain)
        return defaultKeychainReturnValue
    }

    // MARK: - checkKeychainUnlocked

    var checkKeychainUnlockedCallsCount = 0
    var checkKeychainUnlockedReceivedInvocations: [String] = []
    var checkKeychainUnlockedReturnValue: Bool = true
    var checkKeychainUnlockedThrowableError: Error?

    func checkKeychainUnlocked(name: String) throws -> Bool {
        if let error = checkKeychainUnlockedThrowableError {
            throw error
        }
        checkKeychainUnlockedCallsCount += 1
        checkKeychainUnlockedReceivedInvocations.append(name)
        return checkKeychainUnlockedReturnValue
    }

    // MARK: - keychainPath

    var keychainPathCallsCount = 0
    var keychainPathReceivedInvocations: [String] = []
    var keychainPathReturnValue: AbsolutePath = .root
    var keychainPathClosure: ((String) -> AbsolutePath)?

    func keychainPath(name: String) -> AbsolutePath {
        keychainPathCallsCount += 1
        keychainPathReceivedInvocations.append(name)
        return keychainPathClosure.map { $0(name) } ?? keychainPathReturnValue
    }

    // MARK: - setKeyPartitionList

    var setKeyPartitionListCallsCount = 0
    var setKeyPartitionListReceivedArguments: (partitionList: [String], keychain: String, password: String)?
    var setKeyPartitionListReceivedInvocations: [(
        partitionList: [String],
        keychain: String,
        password: String
    )] = []
    var setKeyPartitionListThrowableError: Error?

    func setKeyPartitionList(
        _ partitionList: [String],
        for keychain: String,
        using password: String
    ) throws {
        if let error = setKeyPartitionListThrowableError {
            throw error
        }
        setKeyPartitionListCallsCount += 1
        setKeyPartitionListReceivedArguments = (partitionList, keychain, password)
        setKeyPartitionListReceivedInvocations.append((partitionList, keychain, password))
    }

    // MARK: - setKeyPartitionListForAppleTools

    var setKeyPartitionListForAppleToolsCallsCount = 0
    var setKeyPartitionListForAppleToolsReceivedArguments: (keychain: String, password: String)?
    var setKeyPartitionListForAppleToolsReceivedInvocations: [(keychain: String, password: String)] = []
    var setKeyPartitionListForAppleToolsThrowableError: Error?

    func setKeyPartitionListForAppleTools(
        for keychain: String,
        using password: String
    ) throws {
        if let error = setKeyPartitionListForAppleToolsThrowableError {
            throw error
        }
        setKeyPartitionListForAppleToolsCallsCount += 1
        setKeyPartitionListForAppleToolsReceivedArguments = (keychain, password)
        setKeyPartitionListForAppleToolsReceivedInvocations.append((keychain, password))
    }

    // MARK: - importCertificate

    var importCertificateCallsCount = 0
    var importCertificateReceivedArguments: (
        file: AbsolutePath,
        keychain: AbsolutePath,
        password: String,
        applications: [String]
    )?
    var importCertificateReceivedInvocations: [(
        file: AbsolutePath,
        keychain: AbsolutePath,
        password: String,
        applications: [String]
    )] = []
    var importCertificateThrowableError: Error?

    func importCertificate(
        file: AbsolutePath,
        into keychain: AbsolutePath,
        password: String,
        applications: [String]
    ) throws {
        if let error = importCertificateThrowableError {
            throw error
        }
        importCertificateCallsCount += 1
        importCertificateReceivedArguments = (file, keychain, password, applications)
        importCertificateReceivedInvocations.append((file, keychain, password, applications))
    }

    // MARK: - importP12

    var importP12CallsCount = 0
    var importP12ReceivedArguments: (
        file: AbsolutePath,
        keychain: AbsolutePath,
        p12Password: String,
        applications: [String]
    )?
    var importP12ReceivedInvocations: [(
        file: AbsolutePath,
        keychain: AbsolutePath,
        p12Password: String,
        applications: [String]
    )] = []
    var importP12ThrowableError: Error?

    func importP12(
        file: AbsolutePath,
        into keychain: AbsolutePath,
        p12Password: String,
        applications: [String]
    ) throws {
        if let error = importP12ThrowableError {
            throw error
        }
        importP12CallsCount += 1
        importP12ReceivedArguments = (file, keychain, p12Password, applications)
        importP12ReceivedInvocations.append((file, keychain, p12Password, applications))
    }

    // MARK: - findCertificate

    var findCertificateCallsCount = 0
    var findCertificateReceivedArguments: (name: String, keychain: AbsolutePath)?
    var findCertificateReceivedInvocations: [(name: String, keychain: AbsolutePath)] = []
    var findCertificateReturnValue: Bool = false
    var findCertificateClosure: ((String, AbsolutePath) -> Bool)?

    func findCertificate(named name: String, in keychain: AbsolutePath) -> Bool {
        findCertificateCallsCount += 1
        findCertificateReceivedArguments = (name, keychain)
        findCertificateReceivedInvocations.append((name, keychain))
        return findCertificateClosure.map { $0(name, keychain) } ?? findCertificateReturnValue
    }

    // MARK: - deleteCertificateAndIdentity

    var deleteCertificateAndIdentityCallsCount = 0
    var deleteCertificateAndIdentityCalled: Bool {
        deleteCertificateAndIdentityCallsCount > 0
    }

    var deleteCertificateAndIdentityReceivedArguments: (commonName: String, keychain: AbsolutePath)?
    var deleteCertificateAndIdentityReceivedInvocations: [(
        commonName: String,
        keychain: AbsolutePath
    )] = []
    var deleteCertificateAndIdentityClosure: ((String, AbsolutePath) throws -> Void)?
    var deleteCertificateAndIdentityThrowableError: Error?

    func deleteCertificateAndIdentity(named commonName: String, from keychain: AbsolutePath) throws {
        if let error = deleteCertificateAndIdentityThrowableError {
            throw error
        }
        deleteCertificateAndIdentityCallsCount += 1
        deleteCertificateAndIdentityReceivedArguments = (commonName, keychain)
        deleteCertificateAndIdentityReceivedInvocations.append((commonName, keychain))
        try deleteCertificateAndIdentityClosure?(commonName, keychain)
    }

    // MARK: - setSearchList

    var setSearchListCallsCount = 0
    var setSearchListReceivedArguments: (keychains: [AbsolutePath], domain: KeychainDomain)?
    var setSearchListReceivedInvocations: [(keychains: [AbsolutePath], domain: KeychainDomain)] = []
    var setSearchListThrowableError: Error?
    var setSearchListClosure: (([AbsolutePath], KeychainDomain) throws -> Void)?

    func setSearchList(_ keychains: [AbsolutePath], domain: KeychainDomain) throws {
        setSearchListCallsCount += 1
        setSearchListReceivedArguments = (keychains, domain)
        setSearchListReceivedInvocations.append((keychains, domain))
        if let closure = setSearchListClosure {
            try closure(keychains, domain)
            return
        }
        if let error = setSearchListThrowableError {
            throw error
        }
    }

    // MARK: - exists

    var existsCallsCount = 0
    var existsReceivedInvocations: [String] = []
    var existsReturnValue: Bool = true
    var existsClosure: ((String) -> Bool)?

    func exists(name: String) -> Bool {
        existsCallsCount += 1
        existsReceivedInvocations.append(name)
        return existsClosure.map { $0(name) } ?? existsReturnValue
    }

    // MARK: - staysUnlockKeychain

    var staysUnlockKeychainCallsCount = 0
    var staysUnlockKeychainReceivedArguments: (name: String, timeout: Int)?
    var staysUnlockKeychainReceivedInvocations: [(name: String, timeout: Int)] = []
    var staysUnlockKeychainThrowableError: Error?

    func staysUnlockKeychain(name: String, timeout: Int) throws {
        if let error = staysUnlockKeychainThrowableError {
            throw error
        }
        staysUnlockKeychainCallsCount += 1
        staysUnlockKeychainReceivedArguments = (name, timeout)
        staysUnlockKeychainReceivedInvocations.append((name, timeout))
    }

    // MARK: - listCertificates

    var listCertificatesCallsCount = 0
    var listCertificatesReceivedInvocations: [AbsolutePath] = []
    var listCertificatesReturnValue: IdentityListing = .empty
    var listCertificatesClosure: ((AbsolutePath) throws -> IdentityListing)?
    var listCertificatesThrowableError: Error?

    func listCertificates(in keychain: AbsolutePath) throws -> IdentityListing {
        if let error = listCertificatesThrowableError {
            throw error
        }
        listCertificatesCallsCount += 1
        listCertificatesReceivedInvocations.append(keychain)
        return try listCertificatesClosure.map { try $0(keychain) } ?? listCertificatesReturnValue
    }

    var signingIdentities: IdentityListing = .empty

    func listSigningIdentities(in keychain: AbsolutePath) throws -> IdentityListing {
        signingIdentities
    }

    // MARK: - certificatesBySHA1

    var certificatesBySHA1ReturnValue: [String: Data] = [:]

    func certificatesBySHA1(in keychain: AbsolutePath) throws -> [String: Data] {
        certificatesBySHA1ReturnValue
    }

    // MARK: - setDefaultKeychain

    var setDefaultKeychainCallsCount = 0
    var setDefaultKeychainReceivedArguments: (name: String, domain: KeychainDomain)?
    var setDefaultKeychainReceivedInvocations: [(name: String, domain: KeychainDomain)] = []
    var setDefaultKeychainThrowableError: Error?
    var setDefaultKeychainClosure: ((String, KeychainDomain) throws -> Void)?

    func setDefaultKeychain(name: String, domain: KeychainDomain) throws {
        setDefaultKeychainCallsCount += 1
        setDefaultKeychainReceivedArguments = (name, domain)
        setDefaultKeychainReceivedInvocations.append((name, domain))
        if let closure = setDefaultKeychainClosure {
            try closure(name, domain)
            return
        }
        if let error = setDefaultKeychainThrowableError {
            throw error
        }
    }

    var hasKeychainPreferences = true

    func configuredUserDefaultKeychain() throws -> AbsolutePath? {
        guard hasKeychainPreferences else { return nil }

        return try defaultKeychain(keychainDomain: .user, specifiedKeychains: nil, folder: nil)
    }

    func configuredLoginKeychain() throws -> AbsolutePath? {
        hasKeychainPreferences ? try loginKeychain() : nil
    }

    var loginKeychainReturnValue: AbsolutePath = .root
    func loginKeychain() throws -> AbsolutePath {
        loginKeychainReturnValue
    }

    // MARK: - addKeychain

    var addKeychainCallsCount = 0
    var addKeychainReceivedArguments: (name: String, domain: KeychainDomain, folder: AbsolutePath?)?
    var addKeychainReceivedInvocations: [(
        name: String,
        domain: KeychainDomain,
        folder: AbsolutePath?
    )] = []
    var addKeychainThrowableError: Error?
    var addKeychainClosure: ((String, KeychainDomain, AbsolutePath?) throws -> Void)?

    func addKeychain(
        name: String,
        into domain: KeychainDomain,
        folder: AbsolutePath?
    ) throws {
        addKeychainCallsCount += 1
        addKeychainReceivedArguments = (name, domain, folder)
        addKeychainReceivedInvocations.append((name, domain, folder))
        if let closure = addKeychainClosure {
            try closure(name, domain, folder)
            return
        }
        if let error = addKeychainThrowableError {
            throw error
        }
    }

    // MARK: - listKeychains(for:)

    var listKeychainsForCallsCount = 0
    var listKeychainsForReceivedInvocations: [KeychainDomain] = []
    var listKeychainsForReturnValue: [String] = []
    var listKeychainsForThrowableError: Error?
    var listKeychainsForClosure: ((KeychainDomain) throws -> [String])?

    func listKeychains(for domain: KeychainDomain) throws -> [String] {
        listKeychainsForCallsCount += 1
        listKeychainsForReceivedInvocations.append(domain)
        if let closure = listKeychainsForClosure {
            return try closure(domain)
        }
        if let error = listKeychainsForThrowableError {
            throw error
        }
        return listKeychainsForReturnValue
    }
}
