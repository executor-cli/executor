import Path

/// Prints the post-install summary after a successful (non-dry-run) `match install`.
///
/// Lives in `SecurityKit` (next to the data structs it formats) so it can be unit-tested.
/// The CLI layer in the `executor` target re-exports nothing; both `MatchInstallPrinter`
/// and `IdentityFormatter` are referenced directly through `import SecurityKit`.
///
/// Mirrors `MatchDryRunPrinter`'s plain-`print()` style. The `emit` argument is injected so
/// tests can capture output without stdout redirection.
public enum MatchInstallPrinter {
    /// Prints the full install summary to stdout (profiles, certificates, keychain identities).
    /// - Parameters:
    ///   - profiles: Installed and replaced provisioning profiles.
    ///   - certificates: Imported, skipped, and target keychain for certificates.
    ///   - keychainContents: Identities listed from the keychain after install.
    ///   - keychainSnapshotFailed: When `true`, replaces the identity list with a failure note.
    ///   - emit: Output sink; defaults to `print(_:)`.
    public static func report(
        profiles: MatchInstalledProfiles,
        certificates: MatchInstalledCertificates,
        keychainContents: IdentityListing,
        keychainSnapshotFailed: Bool = false,
        emit: @Sendable (String) -> Void = defaultEmit
    ) {
        emit("Install complete.")

        emit("")
        emit("Profiles installed (\(profiles.installed.count)):")
        if profiles.installed.isEmpty {
            emit("  (none)")
        } else {
            for path in profiles.installed.sorted(by: { $0.pathString < $1.pathString }) {
                emit("  - \(path.basename)")
                emit("    → \(path.pathString)")
            }
        }
        if !profiles.reused.isEmpty {
            emit("  Reused unchanged (\(profiles.reused.count)):")
            for path in profiles.reused {
                emit("    - \(path.basename)")
            }
        }
        if let journal = profiles.journal {
            emit("  Profile recovery journal: \(journal.pathString)")
        }
        if !profiles.replaced.isEmpty {
            emit("  Replaced (\(profiles.replaced.count)):")
            for path in profiles.replaced.sorted(by: { $0.pathString < $1.pathString }) {
                emit("    - \(path.basename)")
            }
        }

        emit("")
        emit(
            "Certificates imported (\(certificates.imported.count)) into \(certificates.keychain.pathString):"
        )
        if certificates.imported.isEmpty {
            emit("  (none)")
        } else {
            for file in certificates.imported.sorted(by: { $0.pathString < $1.pathString }) {
                emit("  - \(file.basename)")
            }
        }
        if !certificates.skipped.isEmpty {
            emit("  Skipped — already present (\(certificates.skipped.count)):")
            for file in certificates.skipped.sorted(by: { $0.pathString < $1.pathString }) {
                emit("    - \(file.basename)")
            }
        }

        emit("")
        if keychainSnapshotFailed {
            emit("Keychain now contains: (snapshot failed; re-run with --verbose for details)")
        } else {
            emit("Keychain now contains:")
            emitSection(
                header: "Matching identities",
                identities: keychainContents.matching,
                emit: emit
            )
            emitSection(
                header: "Valid identities only",
                identities: keychainContents.valid,
                emit: emit
            )
        }

        let total = profiles.installed.count + certificates.imported.count
        let artefactWord = total == 1 ? "artefact" : "artefacts"
        emit("")
        emit("Total: \(total) \(artefactWord) installed this run.")
    }

    /// Default output sink — writes each line to stdout via `print(_:)`.
    public static let defaultEmit: @Sendable (String) -> Void = { print($0) }

    private static func emitSection(
        header: String,
        identities: [Identity],
        emit: @Sendable (String) -> Void
    ) {
        let identityWord = identities.count == 1 ? "identity" : "identities"
        emit("  \(header) (\(identities.count) \(identityWord)):")
        if identities.isEmpty {
            emit("    (none)")
        } else {
            for line in IdentityFormatter.format(identities) {
                emit("  \(line)")
            }
        }
    }
}

/// Renders identities in the same shape as `security find-identity -v` so users can copy a
/// hash directly into `codesign --sign <hash>` without reformatting. Shared between
/// `MatchInstallPrinter` and the `executor security keychain list-certs` leaf so both
/// commands emit identical output.
/// Formats code-signing identities as `<index>) <hash>  "<name>"` — the same shape as `security find-identity
/// -v`.
public enum IdentityFormatter {
    /// - Parameter identities: The list of identities to format.
    public static func format(_ identities: [Identity]) -> [String] {
        identities.map { "  \($0.index)) \($0.hash)  \"\($0.name)\"" }
    }
}
