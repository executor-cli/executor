import CommandLineKit
import Testing
@testable import SecurityKit

@Suite("CommandRunner.Command.redactedCommandLine")
struct CommandRunnerRedactionTests {
    @Test("given_keychain_password_after_dash_p_when_redacted_then_password_is_masked")
    func keychainPassword_isMasked() {
        let command = CommandRunner.Command(
            "/usr/bin/security",
            arguments: ["unlock-keychain", "-p", "s3cr$t pw", "/tmp/Build.keychain-db"]
        )

        #expect(command
            .redactedCommandLine == "/usr/bin/security unlock-keychain -p *** /tmp/Build.keychain-db")
    }

    @Test("given_p12_password_after_dash_P_when_redacted_then_password_is_masked")
    func p12Password_isMasked() {
        let command = CommandRunner.Command(
            "/usr/bin/security",
            arguments: ["import", "/tmp/cert.p12", "-k", "/tmp/Build.keychain-db", "-P", "p12pw", "-A"]
        )

        #expect(
            command.redactedCommandLine
                == "/usr/bin/security import /tmp/cert.p12 -k /tmp/Build.keychain-db -P *** -A"
        )
    }

    @Test("given_generic_password_after_dash_w_when_redacted_then_password_is_masked")
    func genericPassword_isMasked() {
        let command = CommandRunner.Command(
            "/usr/bin/security",
            arguments: ["add-generic-password", "-a", "ci", "-s", "test", "-w", "supersecret"]
        )

        #expect(command.redactedCommandLine == "/usr/bin/security add-generic-password -a ci -s test -w ***")
    }

    @Test("given_set_key_partition_list_when_redacted_then_dash_k_password_is_masked")
    func partitionListPassword_isMasked() {
        let command = CommandRunner.Command(
            "/usr/bin/security",
            arguments: [
                "set-key-partition-list",
                "-S",
                "apple:",
                "-s",
                "-k",
                "secret",
                "/tmp/Build.keychain-db"
            ]
        )

        #expect(
            command.redactedCommandLine
                == "/usr/bin/security set-key-partition-list -S apple: -s -k *** /tmp/Build.keychain-db"
        )
    }

    @Test("given_openssl_pass_argument_when_redacted_then_password_is_masked")
    func opensslPass_isMasked() {
        let command = CommandRunner.Command(
            "/usr/bin/openssl",
            arguments: ["enc", "-aes-256-cbc", "-pass", "pass:rotate-me", "-in", "/tmp/a"]
        )

        #expect(command.redactedCommandLine == "/usr/bin/openssl enc -aes-256-cbc -pass pass:*** -in /tmp/a")
    }

    @Test("given_command_without_secrets_when_redacted_then_it_is_unchanged")
    func commandWithoutSecrets_isUnchanged() {
        let command = CommandRunner.Command(
            "/usr/bin/security",
            arguments: ["find-identity", "-p", "basic", "/tmp/Build.keychain-db"]
        )

        #expect(command
            .redactedCommandLine == "/usr/bin/security find-identity -p basic /tmp/Build.keychain-db")
    }
}
