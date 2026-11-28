import ArgumentParser

/// Keychain-targeting flags used by the `install` and `certs` commands.
struct MatchKeychainArguments: ParsableArguments {
    @Option(
        name: [.customLong("keychain")],
        help: """
        Name (without `.keychain-db`) of the keychain to install certificates into. \
        When omitted, the user's default keychain is used.
        """
    )
    var keychain: String?

    @Option(
        name: [.customLong("keychain-password")],
        help: """
        Password for --keychain. When the named keychain does not exist, it is created \
        with this password. Resolution order: this flag → KEYCHAIN_PASSWORD env → KEY_PASSWORD env. \
        Required (via flag or env var) when --keychain refers to a missing keychain.
        """
    )
    var keychainPassword: String?

    @Option(
        name: [.customLong("p12-password")],
        help: """
        Password for p12 file. Resolution order: this flag → P12_PASSWORD.
        This password is used to install p12/private certificate into the keychain \
        to be able to distribute an app into AppStore or Notarize the app. 
        """
    )
    var p12Password: String?
}
