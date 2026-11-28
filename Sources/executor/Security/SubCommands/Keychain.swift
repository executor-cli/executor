import ArgumentParser
import ExecutorCore
import Foundation
import LoggingKitWrapper
import Path
import SecurityKit

struct Keychain: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "keychain",
        abstract: "Manage macOS keychains: create, unlock, lock, import certificates, find, list-certs, delete.",
        discussion: """
        Thin wrapper around the `security` binary via `KeychainServices`. Useful for ad-hoc keychain \
        debugging and for end-to-end smoke testing the wrapper itself (see Scripts/check_keychain.sh).
        """,
        subcommands: [
            KeychainFactory.Create.self,
            KeychainFactory.Unlock.self,
            KeychainFactory.Lock.self,
            KeychainFactory.Delete.self,
            KeychainFactory.Import.self,
            KeychainFactory.Find.self,
            KeychainFactory.ListCerts.self
        ]
    )
}

private enum KeychainFactory {
    fileprivate struct Create: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "create",
            abstract: "Create a new keychain at ~/Library/Keychains/<name>.keychain-db.",
            discussion: ""
        )

        @Argument(
            help: "Keychain stem (without `.keychain-db`)."
        )
        var name: String

        @Option(
            help: "Password used to lock/unlock the new keychain."
        )
        var password: String

        @Flag(
            help: "Enable verbose logging."
        )
        var verbose: Bool = false

        init() {}

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "keychain-create",
                verbose: verbose
            )
            let service = SecurityKitFactory.makeKeychainServices(logger: logger, verbose: verbose)
            try await service.createKeychain(name: name, using: password)
        }
    }

    fileprivate struct Unlock: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "unlock",
            abstract: "Unlock an existing keychain.",
            discussion: ""
        )

        @Argument(
            help: "Keychain stem (without `.keychain-db`)."
        )
        var name: String

        @Option(
            help: "Password used to unlock the keychain."
        )
        var password: String

        @Flag(
            help: "Enable verbose logging."
        )
        var verbose: Bool = false

        init() {}

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "keychain-unlock",
                verbose: verbose
            )
            let service = SecurityKitFactory.makeKeychainServices(
                logger: logger,
                verbose: verbose
            )
            try await service.unlockKeychain(name: name, using: password)
        }
    }

    fileprivate struct Lock: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "lock",
            abstract: "Lock an existing keychain.",
            discussion: ""
        )

        @Argument(
            help: "Keychain stem (without `.keychain-db`)."
        )
        var name: String

        @Flag(
            help: "Enable verbose logging."
        )
        var verbose: Bool = false

        init() {}

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "keychain-lock",
                verbose: verbose
            )
            let service = SecurityKitFactory.makeKeychainServices(
                logger: logger,
                verbose: verbose
            )
            try await service.lockKeychain(name: name)
        }
    }

    fileprivate struct Delete: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "delete",
            abstract: "Delete an existing keychain from ~/Library/Keychains/.",
            discussion: ""
        )

        @Argument(
            help: "Keychain stem (without `.keychain-db`)."
        )
        var name: String

        @Flag(
            help: "Enable verbose logging."
        )
        var verbose: Bool = false

        init() {}

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "keychain-delete",
                verbose: verbose
            )
            let service = SecurityKitFactory.makeKeychainServices(
                logger: logger,
                verbose: verbose
            )
            try await service.deleteKeychain(name: name)
        }
    }

    fileprivate struct Import: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "import",
            abstract: "Import a certificate file (.cer/.p12) into a keychain.",
            discussion: """
            The certificate is granted access to /usr/bin/codesign and /usr/bin/security so signing \
            operations can use the private key without password prompts.
            """
        )

        @Argument(
            help: "Keychain stem (without `.keychain-db`)."
        )
        var name: String

        @Option(
            help: "Path to the certificate file (.cer or .p12).",
            completion: .file(extensions: ["cer", "p12"]),
            transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
        )
        var cert: AbsolutePath

        @Option(
            help: "Password for the certificate / keychain."
        )
        var password: String

        @Flag(
            help: "Enable verbose logging."
        )
        var verbose: Bool = false

        init() {}

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "keychain-import",
                verbose: verbose
            )
            let service = SecurityKitFactory.makeKeychainServices(
                logger: logger,
                verbose: verbose
            )
            let keychainPath = service.keychainPath(name: name)
            try await service.importCertificate(
                file: cert,
                into: keychainPath,
                password: password,
                applications: KeychainFeature.certsDistributionApplications
            )
        }
    }

    fileprivate struct Find: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "find",
            abstract: "Check whether a certificate with the given common name exists in a keychain.",
            discussion: """
            Exits 0 when the certificate is present, exits 1 when it is missing. Suitable for shell \
            conditionals: `if executor security keychain find <name> --cert-name <cn>; then ...`.
            """
        )

        @Argument(
            help: "Keychain stem (without `.keychain-db`)."
        )
        var name: String

        @Option(
            name: [.customLong("cert-name")],
            help: "Common name (CN) of the certificate to look for."
        )
        var certName: String

        @Flag(
            help: "Enable verbose logging."
        )
        var verbose: Bool = false

        init() {}

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "keychain-find",
                verbose: verbose
            )
            let service = SecurityKitFactory.makeKeychainServices(
                logger: logger,
                verbose: verbose
            )
            let keychainPath = service.keychainPath(name: name)
            if await !service.findCertificate(named: certName, in: keychainPath) {
                throw ExitCode(1)
            }
        }
    }

    fileprivate struct ListCerts: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "list-certs",
            abstract: "List code-signing identities present in a given keychain.",
            discussion: """
            Wraps `security find-identity -p basic <keychain>` and prints identities in the same \
            `1) <SHA1>  "<name>"` shape as the underlying tool. Self-signed entries and \
            not-yet-trusted certs are intentionally included — this command is for inspection, \
            not signing validation. When `--keychain-password` (or env `KEYCHAIN_PASSWORD` / \
            `KEY_PASSWORD`) is provided the keychain is unlocked first; otherwise the keychain \
            is expected to be unlocked already (e.g. immediately after `security match install`) \
            — a locked keychain returns zero identities with a hint.
            """
        )

        @Argument(
            help: "Keychain stem (without `.keychain-db`)."
        )
        var name: String

        @Option(
            name: [.customLong("keychain-password"), .customShort("p")],
            help: """
            Password used to unlock the keychain before listing. Falls back to env \
            KEYCHAIN_PASSWORD then KEY_PASSWORD when omitted.
            """
        )
        var keychainPassword: String?

        @Flag(
            help: "Enable verbose logging."
        )
        var verbose: Bool = false

        init() {}

        func run() async throws {
            let logger = try LoggerWrapperFactory.makeLoggerKitForCLI(
                for: "keychain-list-certs",
                verbose: verbose
            )
            let service = SecurityKitFactory.makeKeychainServices(
                logger: logger,
                verbose: verbose
            )

            guard service.exists(name: name) else {
                throw SecurityError.keychainNotFound(name: name)
            }

            let keychainPath = service.keychainPath(name: name)

            let resolvedPassword = keychainPassword
                ?? SecurityEnvironmentVariables.keychainPassword
                ?? SecurityEnvironmentVariables.machinePassword

            if let pw = resolvedPassword {
                try await service.unlockKeychain(name: name, using: pw)
            }

            let listing = try await service.listCertificates(in: keychainPath)
            print("Keychain: \(keychainPath.pathString)")
            print("")
            Self.printSection(
                header: "Matching identities",
                identities: listing.matching,
                lockedHint: resolvedPassword == nil && listing.isEmpty
            )
            print("")
            Self.printSection(
                header: "Valid identities only",
                identities: listing.valid,
                lockedHint: resolvedPassword == nil && listing.isEmpty
            )
        }

        private static func printSection(
            header: String,
            identities: [Identity],
            lockedHint: Bool
        ) {
            let identityWord = identities.count == 1 ? "identity" : "identities"
            print("\(header) (\(identities.count) \(identityWord)):")
            if identities.isEmpty {
                if lockedHint {
                    print(
                        "  (0 identities — keychain may be locked. Re-run with --keychain-password to unlock first.)"
                    )
                } else {
                    print("  (none)")
                }
            } else {
                for line in IdentityFormatter.format(identities) {
                    print(line)
                }
            }
        }
    }
}
