import CommandLineKit
import ExecutorCore
import Foundation
import Path
import Testing
@testable import SecurityKit

/// Unit tests for `KeychainServicesDefault`. Drives a stubbed `SecurityCommand` to assert
/// the exact argv the wrapper hands to the `security` CLI, plus the pure path/name logic.
/// The login-keychain guard on `deleteKeychain` is exercised here because it is
/// safety-critical: a regression would let the tool wipe user credentials.
@Suite("KeychainServicesDefault")
struct KeychainServicesDefaultTests {
    // MARK: - Pure functions

    @Test("given_name_when_keychainPath_then_appends_keychain_db_suffix_to_keychainsDirectory")
    func keychainPath_appendsExpectedSuffix() throws {
        // GIVEN
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory)

        // WHEN
        let path = sut.keychainPath(name: "Build")

        // THEN
        #expect(path.pathString == "/tmp/keychains-fixture/Build.keychain-db")
    }

    @Test("given_lowercase_login_when_isDefaultKeychain_then_returns_true")
    func isDefaultKeychain_lowercaseLogin_returnsTrue() throws {
        // GIVEN
        let sut = makeSUT()

        // WHEN / THEN — the login keychain is the macOS user default and must always
        // be flagged so callers refuse to delete or recreate it.
        #expect(try sut.isDefaultKeychain(name: "login"))
    }

    @Test("given_mixed_case_login_when_isDefaultKeychain_then_returns_true")
    func isDefaultKeychain_mixedCaseLogin_returnsTrue() throws {
        // GIVEN
        let sut = makeSUT()

        // WHEN / THEN — the check is documented as case-insensitive.
        #expect(try sut.isDefaultKeychain(name: "Login"))
        #expect(try sut.isDefaultKeychain(name: "LOGIN"))
    }

    @Test("given_non_login_name_when_isDefaultKeychain_then_returns_false")
    func isDefaultKeychain_otherName_returnsFalse() throws {
        // GIVEN
        let sut = makeSUT()

        // WHEN / THEN
        #expect(try sut.isDefaultKeychain(name: "Build") == false)
        #expect(try sut.isDefaultKeychain(name: "loginx") == false)
    }

    @Test("given_fileManager_reports_existence_when_exists_then_returns_value_for_keychain_db_path")
    func exists_delegatesToFileManagerWithKeychainDBPath() throws {
        // GIVEN
        let fileManager = FileManagerStub()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        fileManager.fileExistsAtPathClosure = { path in
            path == "/tmp/keychains-fixture/Build.keychain-db"
        }
        let sut = makeSUT(keychainsDirectory: directory, fileManager: fileManager)

        // WHEN
        let exists = sut.exists(name: "Build")

        // THEN
        #expect(exists)
        #expect(fileManager.fileExistsAtPathReceivedPaths == ["/tmp/keychains-fixture/Build.keychain-db"])
    }

    // MARK: - createKeychain

    @Test("given_name_and_password_when_createKeychain_then_returns_keychain_path_and_passes_expected_args")
    func createKeychain_returnsExpectedPathAndArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        command.runSecurityReturnStringUsingReturnValue = "ok"
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        let path = try await sut.createKeychain(name: "Build", using: "secret")

        // THEN
        #expect(path.pathString == "/tmp/keychains-fixture/Build.keychain-db")
        #expect(command.runSecurityReturnStringUsingCallsCount == 1)
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "create-keychain",
            "-p", "secret",
            "/tmp/keychains-fixture/Build.keychain-db"
        ])
    }

    // MARK: - unlockKeychain / staysUnlockKeychain / lockKeychain

    @Test("given_name_and_password_when_unlockKeychain_then_passes_unlock_args")
    func unlockKeychain_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        try await sut.unlockKeychain(name: "Build", using: "secret")

        // THEN
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "unlock-keychain",
            "-p", "secret",
            "/tmp/keychains-fixture/Build.keychain-db"
        ])
    }

    @Test("given_timeout_when_staysUnlockKeychain_then_passes_set_keychain_settings_args")
    func staysUnlockKeychain_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        try await sut.staysUnlockKeychain(name: "Build", timeout: 3_600)

        // THEN — the keychain path is its own argument, so paths with spaces stay one token.
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "set-keychain-settings",
            "-t", "3600",
            "-l", "-u", "/tmp/keychains-fixture/Build.keychain-db"
        ])
    }

    @Test("given_name_when_lockKeychain_then_passes_lock_keychain_args")
    func lockKeychain_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        try await sut.lockKeychain(name: "Build")

        // THEN
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "lock-keychain",
            "/tmp/keychains-fixture/Build.keychain-db"
        ])
    }

    // MARK: - deleteKeychain login-keychain guard

    @Test("given_login_keychain_when_deleteKeychain_then_throws_cannotDeleteDefaultKeychain")
    func deleteKeychain_loginName_throwsCannotDeleteDefaultKeychain() async {
        // GIVEN — safety-critical: deleting the login keychain wipes user credentials.
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)

        // WHEN / THEN
        await #expect {
            try await sut.deleteKeychain(name: "login")
        } throws: { error in
            guard case let SecurityError.cannotDeleteDefaultKeychain(name) = error else {
                return false
            }

            return name == "login"
        }
        // And the wrapper must never reach `security delete-keychain` for the login case.
        #expect(command.runSecurityReturnStringUsingCallsCount == 0)
    }

    @Test("given_non_login_keychain_when_deleteKeychain_then_passes_delete_keychain_args")
    func deleteKeychain_nonLogin_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let files = FileManagerStub()
        files.fileExistsAtPathReturnValue = true
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command, fileManager: files)

        // WHEN
        command.runSecurityReturnStringUsingReturnValue = "/tmp/keychains-fixture/Custom.keychain-db"
        try await sut.deleteKeychain(name: "Build")

        // THEN
        #expect(command.runSecurityReturnStringUsingReceivedInvocations == [
            ["default-keychain", "-d", "user"],
            ["login-keychain"],
            ["delete-keychain", "/tmp/keychains-fixture/Build.keychain-db"]
        ])
        #expect(command.runSecurityReturnStringsUsingReceivedInvocations == [[
            "list-keychains",
            "-d",
            "user"
        ]])
        await #expect(throws: SecurityError.cannotDeleteDefaultKeychain(name: "Custom")) {
            try await sut.deleteKeychain(name: "Custom")
        }
    }

    @Test
    func renamedLoginIsProtectedEvenWhenDefaultIsDifferent() async throws {
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let command = SecurityCommandMock()
        let files = FileManagerStub()
        files.fileExistsAtPathReturnValue = true
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command, fileManager: files)
        command.runSecurityReturnStringUsingClosure = { args in
            args.first == "login-keychain" ? "    \"/tmp/keychains-fixture/Personal.keychain-db\"" :
                "/tmp/keychains-fixture/Other.keychain-db"
        }
        await #expect(throws: SecurityError.cannotDeleteDefaultKeychain(name: "Personal")) {
            try await sut.deleteKeychain(name: "Personal")
        }
        #expect(command.runSecurityReturnStringUsingReceivedInvocations == [
            ["default-keychain", "-d", "user"], ["login-keychain"]
        ])
        #expect(command.runSecurityReturnStringsUsingCallsCount == 0)
    }

    @Test
    func missingPreferencesAllowDedicatedKeychainDeletion() async throws {
        let command = SecurityCommandMock()
        let files = FileManagerStub()
        files.fileExistsAtPathReturnValue = true
        let sut = makeSUT(securityCommand: command, fileManager: files)
        command.runSecurityReturnStringUsingClosure = { args in
            switch args.first {
            case "default-keychain":
                let message = "security: SecKeychainCopyDomainDefault user: A default keychain could not be found."
                throw CommandError.nonZeroExit(.init(exitCode: 1, stderr: Data(message.utf8)))
            case "login-keychain":
                throw CommandError.nonZeroExit(.init(
                    exitCode: 1,
                    stderr: Data(
                        "security: SecKeychainCopyLogin: The specified keychain could not be found.\n"
                            .utf8
                    )
                ))
            default: return ""
            }
        }

        try await sut.deleteKeychain(name: "Build")
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.last == [
            "delete-keychain", sut.keychainPath(name: "Build").pathString
        ])
    }

    @Test(arguments: ["login-keychain", "default-keychain"])
    func configuredKeychainIsProtectedWhenOtherIsAbsent(_ configured: String) async throws {
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        let target = sut.keychainPath(name: "Custom")
        command.runSecurityReturnStringUsingClosure = { args in
            args.first == configured ? target.pathString : "  <NULL>\n"
        }
        await #expect(throws: SecurityError.cannotDeleteDefaultKeychain(name: "Custom")) {
            try await sut.deleteKeychain(name: "Custom")
        }
        #expect(command.runSecurityReturnStringsUsingCallsCount == 0)
    }

    @Test(arguments: [
        "security: SecKeychainCopyLogin: User interaction is not allowed.",
        "security: SecKeychainCopyLogin: -25294\nPermission denied",
        "security: SecKeychainCopyDomainDefault user: -25307",
        ""
    ])
    func unknownLoginFailureBlocksDeletion(_ diagnostic: String) async throws {
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        command.runSecurityReturnStringUsingClosure = { args in
            if args.first == "login-keychain" {
                throw CommandError.nonZeroExit(.init(exitCode: 1, stderr: Data(diagnostic.utf8)))
            }
            return ""
        }
        await #expect(throws: CommandError.self) { try await sut.deleteKeychain(name: "Build") }
        #expect(command.runSecurityReturnStringsUsingCallsCount == 0)
    }

    @Test
    func malformedDefaultBlocksDeletion() async throws {
        let command = SecurityCommandMock()
        command.runSecurityReturnStringUsingReturnValue = "relative.keychain-db"
        let sut = makeSUT(securityCommand: command)
        await #expect(throws: SecurityError.invalidKeychainSearchList) {
            try await sut.deleteKeychain(name: "Build")
        }
        #expect(command.runSecurityReturnStringUsingCallsCount == 1)
    }

    @Test(arguments: ["", "  <NULL>\n"])
    func emptyPreferencesStillFailRequiredLookups(_ output: String) async throws {
        let command = SecurityCommandMock()
        command.runSecurityReturnStringUsingReturnValue = output
        let sut = makeSUT(securityCommand: command)
        await #expect(throws: SecurityError.invalidKeychainSearchList) {
            try await sut.defaultKeychain(keychainDomain: .user, specifiedKeychains: nil, folder: nil)
        }
        await #expect(throws: SecurityError.invalidKeychainSearchList) { try await sut.loginKeychain() }
    }

    @Test
    func signingWithoutLoginUsesDedicatedKeychain() async throws {
        let command = SecurityCommandMock()
        let files = FileManagerStub()
        files.fileExistsAtPathReturnValue = true
        let parser = SecurityIdentitiesUseCaseMock()
        parser.parseIdentitiesFromReturnValue = IdentityListing(valid: [Identity(
            index: 1,
            hash: "A",
            name: "test"
        )])
        let sut = makeSUT(securityCommand: command, identitiesUseCase: parser, fileManager: files)
        let target = sut.keychainPath(name: "Build")
        command.runSecurityReturnStringsUsingReturnValue = [target.pathString]
        command.runSecurityReturnStringUsingClosure = { args in
            if args.first == "login-keychain" {
                let diagnostic = Data("security: SecKeychainCopyLogin: -25294".utf8)
                throw CommandError.nonZeroExit(.init(exitCode: 1, stderr: diagnostic))
            }
            return ""
        }
        var ran = false
        try await sut.withSigningKeychain(name: "Build", password: "fixture") { path in
            #expect(path == target)
            ran = true
        }
        #expect(ran)
    }

    @Test(arguments: [true, false])
    func deletionRemovesOnlyBuildFromLiveList(_ exists: Bool) async throws {
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let command = SecurityCommandMock()
        let files = FileManagerStub()
        files.fileExistsAtPathReturnValue = exists
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command, fileManager: files)
        let login = "/tmp/keychains-fixture/login.keychain-db"
        let target = "/tmp/keychains-fixture/Build.keychain-db"
        let other = "/tmp/Another Folder/Build.keychain-db"
        let added = "/tmp/keychains-fixture/new.keychain-db"
        command.runSecurityReturnStringsUsingReturnValue = [target, other, "    \"\(login)\"", target, added]
        command.runSecurityReturnStringUsingClosure = { [weak command] args in
            if args.first == "list-keychains" {
                command?.runSecurityReturnStringsUsingReturnValue = Array(args.dropFirst(4))
            }
            return login
        }
        try await sut.deleteKeychain(name: "Build")
        let calls = command.runSecurityReturnStringUsingReceivedInvocations
        #expect(calls.contains(["delete-keychain", target]) == exists)
        #expect(calls.last == ["list-keychains", "-d", "user", "-s", other, login, added])
        #expect(try await sut.userSearchList() == [other, login, added]
            .map { try AbsolutePath(validating: $0) })
    }

    // MARK: - setDefaultKeychain / setSearchList

    @Test("given_name_and_domain_when_setDefaultKeychain_then_passes_default_keychain_set_args")
    func setDefaultKeychain_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        try await sut.setDefaultKeychain(name: "Build", domain: .user)

        // THEN
        #expect(command.runSecurityReturnStringsUsingReceivedInvocations.first == [
            "default-keychain",
            "-d", "user",
            "-s", "/tmp/keychains-fixture/Build.keychain-db"
        ])
    }

    @Test("given_paths_when_setSearchList_then_passes_list_keychains_with_paths")
    func setSearchList_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        let paths = try [
            AbsolutePath(validating: "/tmp/login.keychain-db"),
            AbsolutePath(validating: "/tmp/Build.keychain-db")
        ]

        // WHEN
        try await sut.setSearchList(paths, domain: .user)

        // THEN
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "list-keychains",
            "-d", "user",
            "-s",
            "/tmp/login.keychain-db",
            "/tmp/Build.keychain-db"
        ])
    }

    // MARK: - setKeyPartitionList

    @Test("given_list_when_setKeyPartitionList_then_passes_set_key_partition_list_args")
    func setKeyPartitionList_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        try await sut.setKeyPartitionList(
            ["apple:", "codesign:"],
            for: "Build",
            using: "secret"
        )

        // THEN
        #expect(command.runSecurityUsingReceivedInvocations.first == [
            "set-key-partition-list",
            "-S", "apple:,codesign:",
            "-s",
            "-k", "secret",
            "/tmp/keychains-fixture/Build.keychain-db"
        ])
    }

    @Test("given_apple_tools_when_setKeyPartitionListForAppleTools_then_forwards_apple_partition_list")
    func setKeyPartitionListForAppleTools_forwardsAppleList() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        try await sut.setKeyPartitionListForAppleTools(for: "Build", using: "secret")

        // THEN — apple-tool:, apple:, codesign: is the partition list every Apple signing
        // tool checks before reading the private key without prompting for a password.
        #expect(command.runSecurityUsingReceivedInvocations.first == [
            "set-key-partition-list",
            "-S", "apple-tool:,apple:,codesign:",
            "-s",
            "-k", "secret",
            "/tmp/keychains-fixture/Build.keychain-db"
        ])
    }

    // MARK: - importCertificate / importP12

    @Test("given_empty_applications_when_importCertificate_then_emits_dash_A_flag")
    func importCertificate_emptyApplications_emitsDashA() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        let file = try AbsolutePath(validating: "/tmp/cert.cer")
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN
        try await sut.importCertificate(file: file, into: keychain, password: "p", applications: [])

        // THEN
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "import", "/tmp/cert.cer",
            "-k", "/tmp/Build.keychain-db",
            "-A"
        ])
    }

    @Test("given_application_list_when_importCertificate_then_emits_dash_T_per_application")
    func importCertificate_withApplications_emitsDashTPerEntry() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        let file = try AbsolutePath(validating: "/tmp/cert.cer")
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN
        try await sut.importCertificate(
            file: file,
            into: keychain,
            password: "p",
            applications: ["/usr/bin/codesign", "/usr/bin/security"]
        )

        // THEN
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "import", "/tmp/cert.cer",
            "-k", "/tmp/Build.keychain-db",
            "-T", "/usr/bin/codesign",
            "-T", "/usr/bin/security"
        ])
    }

    @Test("given_empty_applications_when_importP12_then_emits_dash_A_flag_and_p12_password")
    func importP12_emptyApplications_emitsDashAAndP12Password() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        let file = try AbsolutePath(validating: "/tmp/cert.p12")
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN
        try await sut.importP12(file: file, into: keychain, p12Password: "p12pw", applications: [])

        // THEN — `-P "<p12pw>"` is the .p12 export password, not the keychain password.
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "import", "/tmp/cert.p12",
            "-k", "/tmp/Build.keychain-db",
            "-P", "p12pw",
            "-A"
        ])
    }

    @Test("given_application_list_when_importP12_then_emits_dash_T_per_application")
    func importP12_withApplications_emitsDashTPerEntry() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        let file = try AbsolutePath(validating: "/tmp/cert.p12")
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN
        try await sut.importP12(
            file: file,
            into: keychain,
            p12Password: "p12pw",
            applications: ["/usr/bin/codesign"]
        )

        // THEN
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "import", "/tmp/cert.p12",
            "-k", "/tmp/Build.keychain-db",
            "-P", "p12pw",
            "-T", "/usr/bin/codesign"
        ])
    }

    // MARK: - findCertificate (error-swallowing)

    @Test("given_security_succeeds_when_findCertificate_then_returns_true")
    func findCertificate_onSuccess_returnsTrue() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN
        let found = await sut.findCertificate(named: "My Cert", in: keychain)

        // THEN
        #expect(found)
        #expect(command.runSecurityUsingReceivedInvocations.first == [
            "find-certificate",
            "-c", "My Cert",
            "/tmp/Build.keychain-db"
        ])
    }

    @Test("given_security_throws_when_findCertificate_then_returns_false")
    func findCertificate_onError_returnsFalse() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        command.runSecurityUsingThrowableError = StubError.notFound
        let sut = makeSUT(securityCommand: command)
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN
        let found = await sut.findCertificate(named: "Missing", in: keychain)

        // THEN — swallowed error path: contract is to return false, not propagate.
        #expect(found == false)
    }

    // MARK: - checkKeychainUnlocked (error-swallowing)

    @Test("given_add_find_delete_succeed_when_checkKeychainUnlocked_then_returns_true")
    func checkKeychainUnlocked_onSuccess_returnsTrue() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let sut = makeSUT(securityCommand: command)

        // WHEN
        let unlocked = try await sut.checkKeychainUnlocked(name: "Build")

        // THEN — wrapper must run add-generic-password, find-generic-password, then
        // delete-generic-password in that order before reporting "unlocked".
        #expect(unlocked)
        #expect(command.runSecurityUsingCallsCount == 3)
        #expect(command.runSecurityUsingReceivedInvocations[0].first == "add-generic-password")
        #expect(command.runSecurityUsingReceivedInvocations[1].first == "find-generic-password")
        #expect(command.runSecurityUsingReceivedInvocations[2].first == "delete-generic-password")
    }

    @Test("given_security_throws_when_checkKeychainUnlocked_then_returns_false")
    func checkKeychainUnlocked_onError_returnsFalse() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        command.runSecurityUsingThrowableError = StubError.notFound
        let sut = makeSUT(securityCommand: command)

        // WHEN
        let unlocked = try await sut.checkKeychainUnlocked(name: "Build")

        // THEN — swallowed error path: contract is to return false, not propagate.
        #expect(unlocked == false)
    }

    // MARK: - deleteCertificateAndIdentity

    @Test("given_delete_identity_throws_when_deleteCertificateAndIdentity_then_still_runs_delete_certificate")
    func deleteCertificateAndIdentity_runsBothCommandsEvenOnFirstFailure() async throws {
        // GIVEN — first call (delete-identity) throws, second (delete-certificate) succeeds.
        // The wrapper is documented as idempotent: either may have nothing to delete.
        let command = SecurityCommandMock()
        var seenSubcommands: [String] = []
        command.runSecurityUsingClosure = { parameters in
            guard let first = parameters.first else { return }

            seenSubcommands.append(first)
            if first == "delete-identity" {
                throw StubError.notFound
            }
        }
        let sut = makeSUT(securityCommand: command)
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN — must not propagate the swallowed delete-identity failure.
        try await sut.deleteCertificateAndIdentity(named: "My Cert", from: keychain)

        // THEN
        #expect(seenSubcommands == ["delete-identity", "delete-certificate"])
    }

    // MARK: - listKeychain / defaultKeychain / listKeychains / listCertificates

    @Test("given_nil_specifiedKeychains_when_listKeychain_then_passes_list_keychains_with_domain")
    func listKeychain_noSpecified_passesDomainOnly() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        command.runSecurityReturnStringsUsingReturnValue = ["\"/tmp/login.keychain-db\""]
        let sut = makeSUT(securityCommand: command)

        // WHEN
        let result = try await sut.listKeychain(keychainDomain: .user, specifiedKeychains: nil, folder: nil)

        // THEN — quotes and surrounding whitespace are stripped from each output line.
        #expect(result == ["/tmp/login.keychain-db"])
        #expect(command.runSecurityReturnStringsUsingReceivedInvocations.first == [
            "list-keychains",
            "-d", "user"
        ])
    }

    @Test("given_specifiedKeychains_when_listKeychain_then_uses_one_dash_s")
    func listKeychain_withSpecified_usesOneDashS() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        let directory = try AbsolutePath(validating: "/tmp/keychains-fixture")
        let sut = makeSUT(keychainsDirectory: directory, securityCommand: command)

        // WHEN
        _ = try await sut.listKeychain(
            keychainDomain: .user,
            specifiedKeychains: ["Build", "Another"],
            folder: nil
        )

        // THEN
        #expect(command.runSecurityReturnStringsUsingReceivedInvocations.first == [
            "list-keychains",
            "-d", "user",
            "-s", "/tmp/keychains-fixture/Build.keychain-db",
            "/tmp/keychains-fixture/Another.keychain-db"
        ])
    }

    @Test(
        "given_security_output_with_leading_whitespace_and_quotes_when_listKeychain_then_strips_both"
    )
    func listKeychain_stripsLeadingWhitespaceAndSurroundingQuotes() async throws {
        // GIVEN — reproduces the exact line shape `security list-keychains -d user` prints:
        // four leading spaces, the path wrapped in double quotes. The mix-and-match below
        // exercises every variation a real CLI invocation can produce on the same call.
        let command = SecurityCommandMock()
        command.runSecurityReturnStringsUsingReturnValue = [
            "    \"/Users/amine/Library/Keychains/login.keychain-db\"",
            "\t  \"/Users/amine/Library/Keychains/build.keychain-db\"  ",
            "/Users/amine/Library/Keychains/no-leading-space.keychain-db",
            "    /Users/amine/Library/Keychains/unquoted.keychain-db    "
        ]
        let sut = makeSUT(securityCommand: command)

        // WHEN
        let result = try await sut.listKeychain(
            keychainDomain: .user,
            specifiedKeychains: nil,
            folder: nil
        )

        // THEN — trimmingCharacters(.whitespacesAndNewlines) strips the leading 4-space
        // indent + any trailing whitespace, and replacingOccurrences("\"") strips the
        // surrounding quotes. Unquoted lines pass through untouched after trimming.
        #expect(result == [
            "/Users/amine/Library/Keychains/login.keychain-db",
            "/Users/amine/Library/Keychains/build.keychain-db",
            "/Users/amine/Library/Keychains/no-leading-space.keychain-db",
            "/Users/amine/Library/Keychains/unquoted.keychain-db"
        ])
    }

    @Test("given_security_returns_quoted_path_when_defaultKeychain_then_returns_unquoted_AbsolutePath")
    func defaultKeychain_parsesAndUnquotesOutput() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        command.runSecurityReturnStringUsingReturnValue = "    \"/tmp/login.keychain-db\"\n"
        let sut = makeSUT(securityCommand: command)

        // WHEN
        let path = try await sut.defaultKeychain(
            keychainDomain: .user,
            specifiedKeychains: nil,
            folder: nil
        )

        // THEN
        #expect(path.pathString == "/tmp/login.keychain-db")
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "default-keychain",
            "-d", "user"
        ])
    }

    @Test("given_domain_when_listKeychains_then_passes_list_keychains_with_domain")
    func listKeychains_passesExpectedArgs() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        command.runSecurityReturnStringsUsingReturnValue = ["    \"/a b\"", "/c"]
        let sut = makeSUT(securityCommand: command)

        // WHEN
        let result = try await sut.listKeychains(for: .system)

        // THEN
        #expect(result == ["/a b", "/c"])
        #expect(command.runSecurityReturnStringsUsingReceivedInvocations.first == [
            "list-keychains",
            "-d", "system"
        ])
    }

    @Test("given_security_output_when_listCertificates_then_delegates_to_identitiesUseCase")
    func listCertificates_delegatesToIdentitiesUseCase() async throws {
        // GIVEN
        let command = SecurityCommandMock()
        command.runSecurityReturnStringUsingReturnValue = "raw find-identity output"
        let parser = SecurityIdentitiesUseCaseMock()
        let expected = IdentityListing(
            matching: [Identity(index: 1, hash: "AAA", name: "Apple Dev")],
            valid: [Identity(index: 1, hash: "AAA", name: "Apple Dev")]
        )
        parser.parseIdentitiesFromReturnValue = expected
        let sut = makeSUT(securityCommand: command, identitiesUseCase: parser)
        let keychain = try AbsolutePath(validating: "/tmp/Build.keychain-db")

        // WHEN
        let listing = try await sut.listCertificates(in: keychain)

        // THEN
        #expect(listing == expected)
        #expect(parser.parseIdentitiesFromReceivedOutput == "raw find-identity output")
        #expect(command.runSecurityReturnStringUsingReceivedInvocations.first == [
            "find-identity",
            "-p", "basic",
            "/tmp/Build.keychain-db"
        ])
    }

    @Test
    func signingIdentitiesUseCodesigningAndPreserveBothSections() async throws {
        let command = SecurityCommandMock()
        let hash = String(repeating: "A", count: 40)
        command.runSecurityReturnStringUsingReturnValue = """
        Matching identities
          1) \(hash) "Apple Distribution"
          2) \(String(repeating: "B", count: 40)) "Invalid"
        Valid identities only
          1) \(hash) "Apple Distribution"
        """
        let sut = makeSUT(securityCommand: command, identitiesUseCase: SecurityIdentitiesUseCaseDefault())
        let path = try AbsolutePath(validating: "/tmp/Build Keychain.keychain-db")
        let result = try await sut.listSigningIdentities(in: path)
        #expect(result.matching.count == 2)
        #expect(result.valid.map(\.hash) == [hash])
        #expect(command.runSecurityReturnStringUsingReceivedInvocations == [
            ["find-identity", "-p", "codesigning", path.pathString]
        ])
    }

    // MARK: - Helpers

    private func makeSUT(
        keychainsDirectory: AbsolutePath = AbsolutePath.temporary,
        securityCommand: any SecurityCommand = SecurityCommandMock(),
        identitiesUseCase: any SecurityIdentitiesUseCase = SecurityIdentitiesUseCaseMock(),
        fileManager: any FileManagerProtocol = FileManagerStub()
    ) -> KeychainServicesDefault {
        KeychainServicesDefault(
            logger: NoopLoggerWrapper(),
            verbose: false,
            securityCommand: securityCommand,
            identitiesUseCase: identitiesUseCase,
            keychainsDirectory: keychainsDirectory,
            fileManager: fileManager
        )
    }
}

private enum StubError: Error, Equatable {
    case notFound
}

/// Minimal `FileManagerProtocol` stub. Only `fileExists(atPath:)` is recorded — the SUT
/// never reaches the other members for the cases exercised here.
private final class FileManagerStub: FileManagerProtocol, @unchecked Sendable {
    private(set) var fileExistsAtPathReceivedPaths: [String] = []
    var fileExistsAtPathClosure: ((String) -> Bool)?
    var fileExistsAtPathReturnValue: Bool = false

    func fileExists(atPath path: String) -> Bool {
        fileExistsAtPathReceivedPaths.append(path)
        return fileExistsAtPathClosure.map { $0(path) } ?? fileExistsAtPathReturnValue
    }

    var currentDirectoryPath: String {
        ""
    }

    @discardableResult
    func createFile(
        atPath _: String,
        contents _: Data?,
        attributes _: [FileAttributeKey: Any]?
    ) -> Bool {
        false
    }

    func removeItem(atPath _: String) throws {}
    func removeItem(at _: URL) throws {}
    func contents(atPath _: String) -> Data? {
        nil
    }

    func isDirectory(at _: URL) -> Bool {
        false
    }

    func contentsOfDirectory(
        at _: URL,
        includingPropertiesForKeys _: [URLResourceKey]?,
        options _: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL] {
        []
    }

    func createDirectory(
        atPath _: String,
        withIntermediateDirectories _: Bool,
        attributes _: [FileAttributeKey: Any]?
    ) throws {}

    func createDirectory(
        at _: URL,
        withIntermediateDirectories _: Bool,
        attributes _: [FileAttributeKey: Any]?
    ) throws {}

    func moveItem(atPath _: String, toPath _: String) throws {}
    func copyItem(atPath _: String, toPath _: String) throws {}
    func pathForCLI(withName _: String) -> String? {
        nil
    }
}
