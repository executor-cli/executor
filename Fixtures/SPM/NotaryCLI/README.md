# Notarize a SwiftPM CLI

`notary-hello` is a standalone Swift executable with no dependencies. The fixture uses Executor to build a universal macOS binary, sign it, create a Developer ID installer, submit it to Apple and staple the ticket. No provisioning profile or App Store app record is needed.

## Build locally

From the repository root, run `mise run notary-cli:smoke`. This builds the release executable and checks the greeting with and without a name. It requires no credentials.

## Submit to Apple

Use macOS with full Xcode, Python 3 and mise. From this fixture directory, run `mise run setup`. It creates a private `.env` template if missing and builds the repository's release Executor when needed. Use `EXECUTOR_BIN` with an absolute path to test another build.

Fill in `.env` from your secret manager. Keep the template free of real values.

- Configure S3 access, `TEAM_APPLE_ID`, `ENCRYPTION_SECRET` and `P12_PASSWORD` for the encrypted Match collection. The team’s `certs/Notary/` directory needs the Developer ID Application and Developer ID Installer identities with private keys.
- Set the App Store Connect API issuer ID, key ID and private key. The template expects base64 of the entire .p8 file, including the BEGIN and END lines. The key must have access to Apple’s notary service.

```bash
mise run notarize 1 1.0.0
```

The equivalent root command is `mise run notary-cli:pkg 1 1.0.0`. This sends the signed package to Apple. Run one signing job at a time on the same macOS account. The task temporarily prepends a unique signing keychain to the user search list and restores the list and deletes the temporary keychain on exit. It leaves the signed installer under `.deploy/<version>-<build>-<unique-id>/exports/notary-hello.pkg`.

## Verify the artifact

The notarization task checks the installer signature, stapled ticket and Gatekeeper assessment. It expands the package in a temporary directory, verifies both CPU architectures and the code signature, and runs the packaged CLI without installing it. Repeat with `mise run verify /path/to/notary-hello.pkg` for a trusted fixture build.

Keep `.env`, logs, local key material and output directories out of commits. The fixture ignores them by default.
