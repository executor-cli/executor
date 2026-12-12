import ArgumentParser

/// Keychain-targeting flags used by the `install` and `certs` commands.
struct MatchKeychainArguments: ParsableArguments {
    @Option(
        name: [.customLong("keychain")],
        help: """
        Name without extension. Full install deletes and recreates this build keychain. Login is protected. \
        The certs command alone can use the default when omitted.
        """
    )
    var keychain: String?

    @Option(
        name: [.customLong("keychain-password")],
        help: """
        Full install creates the dedicated keychain with this password or KEYCHAIN_PASSWORD.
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
